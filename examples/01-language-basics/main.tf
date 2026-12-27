# The Terraform language without AWS: no account, credentials or cost.
#
#   make apply EX=01-language-basics
#   terraform -chdir=examples/01-language-basics console    # try expressions live

terraform {
  required_version = ">= 1.11"
}

# --- Locals: named expressions ------------------------------------------------

locals {
  # Conditional: condition ? if_true : if_false
  is_prod       = var.environment == "prod"
  instance_size = local.is_prod ? "m7g.large" : "t4g.micro"

  # merge: later maps win, which makes defaults easy to override.
  tags = merge(
    { ManagedBy = "terraform", Environment = var.environment },
    var.extra_tags,
  )

  # for + if: filter a map. { } builds a map, [ ] builds a list.
  public_services = { for name, svc in var.services : name => svc if svc.public }
  service_urls    = [for name, svc in var.services : "http://${name}.internal:${svc.port}"]

  # Grouping (...) collects every service that shares a key.
  services_by_visibility = {
    for name, svc in var.services : (svc.public ? "public" : "private") => name...
  }

  # cidrsubnet(range, extra_bits, index): /16 + 8 bits = /24 networks.
  subnets = { for i, az in ["a", "b", "c"] : az => cidrsubnet("10.0.0.0/16", 8, i) }

  # flatten turns nested loops into one list; then key it for for_each.
  rules = {
    for rule in flatten([
      for name, svc in var.services : [
        for cidr in svc.allowed_cidrs : { service = name, port = svc.port, cidr = cidr }
      ]
    ]) : "${rule.service}-${rule.cidr}" => rule
  }

  # try returns the first expression that doesn't fail.
  api_port = try(var.services["api"].port, 8080)
}

# --- Resources ----------------------------------------------------------------
# terraform_data is built in and creates nothing real. The meta-arguments below
# work the same on every aws_* resource.

# for_each: one instance per key, addressed as terraform_data.service["api"].
# Prefer it to count: removing one key leaves the others untouched, while
# removing a list item with count renumbers everything after it.
resource "terraform_data" "service" {
  for_each = var.services

  input = {
    name = each.key
    port = each.value.port
    size = local.instance_size
  }
}

# count: best kept for "zero or one".
resource "terraform_data" "only_in_prod" {
  count = local.is_prod ? 1 : 0

  input = "monitoring"
}

# lifecycle: replace this whenever another value changes, and check assumptions.
resource "terraform_data" "release" {
  input = "deployed ${var.app_version}"

  lifecycle {
    replace_triggered_by = [terraform_data.version]

    precondition {
      condition     = !local.is_prod || !endswith(var.app_version, "-beta")
      error_message = "Beta versions can't go to prod."
    }
  }
}

resource "terraform_data" "version" {
  input = var.app_version
}

# check: warns without blocking the apply.
check "has_public_service" {
  assert {
    condition     = length(local.public_services) > 0
    error_message = "No service is public. Is that intended?"
  }
}
