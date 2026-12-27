# beanstalk

Deploys source code with Elastic Beanstalk, which creates and runs the servers, load
balancer, scaling and rolling updates for you.

## Usage

```hcl
module "app" {
  source = "../../modules/beanstalk"

  name       = "shop"
  source_dir = "${path.module}/src"
  platform   = "Node.js 24"
  vpc_id     = module.vpc.vpc_id

  instance_subnet_ids      = module.vpc.private_subnet_ids
  load_balancer_subnet_ids = module.vpc.public_subnet_ids
}
```

Runnable: [examples/10-beanstalk](../../examples/10-beanstalk)

## Two shapes

| | `load_balanced = true` | `load_balanced = false` |
| --- | --- | --- |
| Servers | 2 to 4, private | 1, with a public IP |
| `instance_subnet_ids` | Private subnets with NAT | Public subnets |
| Updates | Rolling, at full capacity | Short downtime |
| HTTPS | Supported | Not supported by this module |
| USD/month | ~75 including NAT | ~10 |

## Your code

What Beanstalk expects depends on the platform. For the common ones:

| Platform | Starts | Dependencies |
| --- | --- | --- |
| Python | `application` in `application.py` | `requirements.txt` |
| Node.js | `npm start` | `package.json` |
| Docker | `Dockerfile` or `docker-compose.yml` | In the image |

A `Procfile` overrides the start command. The directory is uploaded as it is, so leave
out `node_modules`, virtual environments and `.env` files.

## When something fails

```sh
aws elasticbeanstalk describe-events --environment-name NAME-env --max-items 20
```

Then open a shell with `aws ssm start-session --target INSTANCE_ID` and read
`/var/log/eb-engine.log` and `/var/log/web.stdout.log`.

## Good to know

- Servers, load balancer and scaling group belong to Beanstalk. Change them through this
  module, since manual changes get overwritten.
- The newest platform patch is selected on each plan, so an apply can include a platform
  update. Patches are also installed weekly at `maintenance_window`.
- Moving to another language version can be refused in place. If so, create a second
  environment and switch your DNS record to it.
- `environment` is visible in the console. Keep passwords in Secrets Manager and grant
  access through `policies`.
- Beanstalk can't request encrypted disks. Turn on "EBS encryption by default" for the
  region.
- Beanstalk itself is free. You pay for what it creates.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| instance\_subnet\_ids | Subnets for the servers: private ones with NAT when load balanced, public ones otherwise. | `list(string)` | n/a | yes |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| platform | Language and version as AWS names it, e.g. "Python 3.13", "Node.js 24", "Corretto 21", "PHP 8.4" or "Docker".<br/>List them with: aws elasticbeanstalk list-available-solution-stacks | `string` | n/a | yes |
| source\_dir | Directory with the application source. It is zipped and deployed as is. | `string` | n/a | yes |
| vpc\_id | VPC of the environment. | `string` | n/a | yes |
| certificate\_arn | Issued ACM certificate in the same region. | `string` | `null` | no |
| enable\_https | Serve HTTPS on 443 and redirect HTTP to it. Requires load\_balanced and certificate\_arn. | `bool` | `false` | no |
| environment | Environment variables. Visible in the console, so never put secrets here. | `map(string)` | `{}` | no |
| health\_check\_path | Path that answers 200 when the application is healthy. Used when load balanced. | `string` | `"/"` | no |
| instance\_type | EC2 instance type. Dependencies with compiled code must support its architecture (t4g is arm64). | `string` | `"t4g.micro"` | no |
| load\_balanced | true: load balancer and auto scaling. false: one public server, cheap but with downtime during updates. | `bool` | `true` | no |
| load\_balancer\_subnet\_ids | Public subnets in at least two AZs. Required when load balanced. | `list(string)` | `[]` | no |
| log\_retention\_days | How long to keep logs. | `number` | `14` | no |
| maintenance\_window | Weekly start of automatic platform updates, in UTC. | `string` | `"Sun:03:00"` | no |
| max\_size | Maximum number of servers when load balanced. | `number` | `4` | no |
| min\_size | Minimum number of servers when load balanced. | `number` | `2` | no |
| policies | IAM policy documents (JSON) for the application, keyed by name. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| cname | Host name of the environment. Point your DNS record here. |
| environment\_name | Environment name, as used by the eb and aws command line tools. |
| role\_name | IAM role name of the servers. |
| security\_group\_id | Security group of the servers, e.g. to grant them database access. |
| url | URL of the environment. With HTTPS, use your certificate's domain instead. |
<!-- END_TF_DOCS -->
