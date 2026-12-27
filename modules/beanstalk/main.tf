# Elastic Beanstalk: give it source code and it runs the servers, load balancer,
# scaling and deployments. Everything below is a normal AWS resource in your
# account, but Beanstalk owns it: change settings here, never on the resources.

data "aws_caller_identity" "current" {}

# The newest patch release of the chosen platform. An apply after an AWS release
# updates the environment, as the weekly maintenance window below would.
data "aws_elastic_beanstalk_solution_stack" "this" {
  most_recent = true
  name_regex  = "^64bit Amazon Linux 2023 v[0-9.]+ running ${replace(var.platform, ".", "\\.")}$"
}

data "aws_ec2_instance_type" "this" {
  instance_type = var.instance_type
}

locals {
  architecture = contains(data.aws_ec2_instance_type.this.supported_architectures, "arm64") ? "arm64" : "x86_64"
}

# --- Source code ---------------------------------------------------------------

data "archive_file" "this" {
  type        = "zip"
  source_dir  = var.source_dir
  output_path = "${path.root}/.build/${var.name}.zip"
  excludes    = ["__pycache__"]
}

locals {
  # Derived from the content, so a new version is deployed only when code changes.
  version = substr(data.archive_file.this.output_sha256, 0, 12)
}

module "bundles" {
  source = "../s3-bucket"

  bucket_name   = "${var.name}-bundles-${data.aws_caller_identity.current.account_id}"
  force_destroy = true # only build output, which can be recreated
}

resource "aws_s3_object" "bundle" {
  bucket = module.bundles.id
  key    = "${local.version}.zip"
  source = data.archive_file.this.output_path

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_elastic_beanstalk_application" "this" {
  name = var.name
}

resource "aws_elastic_beanstalk_application_version" "this" {
  name        = "${var.name}-${local.version}"
  application = aws_elastic_beanstalk_application.this.name
  bucket      = module.bundles.id
  key         = aws_s3_object.bundle.key

  # The running version can't be deleted: deploy the new one first.
  lifecycle {
    create_before_destroy = true
  }
}

# --- IAM -----------------------------------------------------------------------
#   service role  - used by Beanstalk to check health and update the platform
#   instance role - used by the servers, and so by your application

data "aws_iam_policy_document" "service_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["elasticbeanstalk.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = ["elasticbeanstalk"]
    }
  }
}

resource "aws_iam_role" "service" {
  name_prefix        = "${var.name}-eb-"
  assume_role_policy = data.aws_iam_policy_document.service_trust.json
}

resource "aws_iam_role_policy_attachment" "service" {
  for_each = toset([
    "arn:aws:iam::aws:policy/service-role/AWSElasticBeanstalkEnhancedHealth",
    "arn:aws:iam::aws:policy/AWSElasticBeanstalkManagedUpdatesCustomerRolePolicy",
  ])

  role       = aws_iam_role.service.name
  policy_arn = each.key
}

data "aws_iam_policy_document" "instance_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "instance" {
  name_prefix        = "${var.name}-ec2-"
  assume_role_policy = data.aws_iam_policy_document.instance_trust.json
}

resource "aws_iam_role_policy_attachment" "instance" {
  for_each = toset([
    "arn:aws:iam::aws:policy/AWSElasticBeanstalkWebTier",
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore", # shell without SSH
  ])

  role       = aws_iam_role.instance.name
  policy_arn = each.key
}

# The AWS policy above only covers buckets named elasticbeanstalk-*.
data "aws_iam_policy_document" "bundles" {
  statement {
    actions   = ["s3:GetObject", "s3:GetObjectVersion"]
    resources = ["${module.bundles.arn}/*"]
  }
}

resource "aws_iam_role_policy" "bundles" {
  name   = "read-bundles"
  role   = aws_iam_role.instance.id
  policy = data.aws_iam_policy_document.bundles.json
}

resource "aws_iam_role_policy" "extra" {
  for_each = var.policies

  name   = each.key
  role   = aws_iam_role.instance.id
  policy = each.value
}

resource "aws_iam_instance_profile" "this" {
  name_prefix = "${var.name}-"
  role        = aws_iam_role.instance.name
}

# --- Network -------------------------------------------------------------------
# Beanstalk adds its own group that lets the load balancer (or, without one, the
# internet) reach port 80. This extra group has no inbound rules: it gives other
# modules something stable to refer to, e.g. for database access.

resource "aws_security_group" "this" {
  name_prefix = "${var.name}-eb-"
  description = "Beanstalk servers ${var.name}"
  vpc_id      = var.vpc_id

  tags = { Name = "${var.name}-eb" }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_vpc_security_group_egress_rule" "all" {
  security_group_id = aws_security_group.this.id
  description       = "All outbound (packages, AWS APIs)"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# --- Environment ---------------------------------------------------------------
# Beanstalk is configured with namespace/name/value options. Full list:
# https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/command-options-general.html

locals {
  settings = {
    "aws:elasticbeanstalk:environment" = {
      EnvironmentType = var.load_balanced ? "LoadBalanced" : "SingleInstance"
      ServiceRole     = aws_iam_role.service.name
    }

    "aws:ec2:vpc" = {
      VPCId                    = var.vpc_id
      Subnets                  = join(",", sort(var.instance_subnet_ids))
      AssociatePublicIpAddress = tostring(!var.load_balanced)
    }

    "aws:ec2:instances" = {
      InstanceTypes          = var.instance_type
      SupportedArchitectures = local.architecture
    }

    "aws:autoscaling:launchconfiguration" = {
      IamInstanceProfile = aws_iam_instance_profile.this.name
      SecurityGroups     = aws_security_group.this.id
      DisableIMDSv1      = "true"
      RootVolumeType     = "gp3"
    }

    "aws:elasticbeanstalk:healthreporting:system" = {
      SystemType = "enhanced" # required by managed updates
    }

    # Weekly platform patches. Times are UTC.
    "aws:elasticbeanstalk:managedactions" = {
      ManagedActionsEnabled        = "true"
      PreferredStartTime           = var.maintenance_window
      ServiceRoleForManagedUpdates = aws_iam_role.service.name
    }

    "aws:elasticbeanstalk:managedactions:platformupdate" = {
      UpdateLevel = "minor"
    }

    "aws:elasticbeanstalk:cloudwatch:logs" = {
      StreamLogs        = "true"
      DeleteOnTerminate = "true"
      RetentionInDays   = tostring(var.log_retention_days)
    }

    "aws:elasticbeanstalk:application:environment" = var.environment
  }

  load_balanced_settings = {
    "aws:elasticbeanstalk:environment" = {
      LoadBalancerType = "application"
    }

    "aws:ec2:vpc" = {
      ELBSubnets = join(",", sort(var.load_balancer_subnet_ids))
      ELBScheme  = "public"
    }

    "aws:elasticbeanstalk:environment:process:default" = {
      HealthCheckPath = var.health_check_path
    }

    "aws:autoscaling:asg" = {
      MinSize = tostring(var.min_size)
      MaxSize = tostring(var.max_size)
    }

    "aws:autoscaling:trigger" = {
      MeasureName    = "CPUUtilization"
      Statistic      = "Average"
      Unit           = "Percent"
      LowerThreshold = "25"
      UpperThreshold = "60"
    }

    # Start an extra batch first, so capacity never drops during a deployment.
    "aws:elasticbeanstalk:command" = {
      DeploymentPolicy = "RollingWithAdditionalBatch"
    }

    # The same care for changes that replace servers, such as the instance type.
    "aws:autoscaling:updatepolicy:rollingupdate" = {
      RollingUpdateEnabled = "true"
      RollingUpdateType    = "Health"
    }
  }

  https_settings = {
    "aws:elbv2:listener:443" = {
      Protocol           = "HTTPS"
      SSLCertificateArns = var.certificate_arn
      SSLPolicy          = "ELBSecurityPolicy-TLS13-1-2-Res-2021-06"
    }
  }

  # One flat list of { namespace, name, value }.
  all_settings = flatten([
    for group in [
      local.settings,
      var.load_balanced ? local.load_balanced_settings : {},
      var.enable_https ? local.https_settings : {},
      ] : [
      for namespace, options in group : [
        for name, value in options : { namespace = namespace, name = name, value = value }
      ]
    ]
  ])
}

resource "aws_elastic_beanstalk_environment" "this" {
  name                = "${var.name}-env"
  application         = aws_elastic_beanstalk_application.this.name
  version_label       = aws_elastic_beanstalk_application_version.this.name
  solution_stack_name = data.aws_elastic_beanstalk_solution_stack.this.name

  dynamic "setting" {
    for_each = local.all_settings

    content {
      namespace = setting.value.namespace
      name      = setting.value.name
      value     = setting.value.value
    }
  }

  # Needed while starting, and also while shutting down on destroy.
  depends_on = [
    aws_iam_role_policy_attachment.service,
    aws_iam_role_policy_attachment.instance,
    aws_iam_role_policy.bundles,
    aws_iam_role_policy.extra,
    aws_vpc_security_group_egress_rule.all,
  ]
}

# Beanstalk has no option for an HTTP to HTTPS redirect, so add a rule to the
# listener it created.
data "aws_lb_listener" "http" {
  count = var.enable_https ? 1 : 0

  load_balancer_arn = aws_elastic_beanstalk_environment.this.load_balancers[0]
  port              = 80
}

resource "aws_lb_listener_rule" "https_redirect" {
  count = var.enable_https ? 1 : 0

  listener_arn = data.aws_lb_listener.http[0].arn
  priority     = 1

  action {
    type = "redirect"

    redirect {
      protocol    = "HTTPS"
      port        = "443"
      status_code = "HTTP_301"
    }
  }

  condition {
    path_pattern {
      values = ["/*"]
    }
  }
}
