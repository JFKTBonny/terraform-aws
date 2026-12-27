# vpc

A network split into three tiers, spread over two to four Availability Zones.
Almost everything else in this repository runs inside one.

```
                    internet
                       |
                internet gateway
                       |
 public    /20 per AZ  |  load balancers, NAT gateways
 private   /20 per AZ  |  servers, containers: outbound only, through NAT
 database  /20 per AZ     databases: no route to the internet at all
```

## Usage

```hcl
module "vpc" {
  source = "../../modules/vpc"

  name             = "shop"
  cidr_block       = "10.0.0.0/16"
  nat_gateway_mode = "single"
}
```

Runnable: [examples/04-vpc](../../examples/04-vpc)

## How it works

- The range is divided into 16 equal blocks, four reserved per tier. You can go
  from two to four AZs later without renumbering existing subnets.
- Subnet outputs wait for routing to be ready, so servers that install packages at
  boot don't start before they have internet access.
- The default security group is stripped of all rules. Anything that forgets to
  choose a group is unreachable instead of accidentally open.
- S3 traffic from private and database subnets uses a free gateway endpoint and
  never touches NAT.

## Choosing a NAT mode

| `nat_gateway_mode` | USD/month | If one AZ fails | Good for |
| --- | --- | --- | --- |
| `none` | 0 | - | Public-only servers, learning |
| `single` | ~37 | Private subnets may lose outbound internet | Development |
| `per_az` | ~37 per AZ | Other AZs keep working | Production |

Traffic through NAT is billed per GB on top. Figures are us-east-1 estimates and
include the public IP address.

## Good to know

- **Changing `cidr_block` replaces the whole network** and everything in it. Choose
  a range that doesn't overlap with networks you may connect to later.
- Without NAT, private subnets can't download packages or images, apart from what
  comes through S3.
- Subnets never assign public IPs by themselves. Ask for one per server.
- For load balancers created by Kubernetes, set the subnet tags shown in
  [examples/11-eks](../../examples/11-eks).

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| az\_count | How many Availability Zones to spread subnets over. | `number` | `2` | no |
| cidr\_block | IPv4 range of the VPC. Avoid overlaps with networks you may later peer with. | `string` | `"10.0.0.0/16"` | no |
| enable\_flow\_logs | Record all VPC traffic metadata to CloudWatch Logs (billed per GB). | `bool` | `false` | no |
| flow\_logs\_retention\_days | How long to keep flow logs. | `number` | `30` | no |
| nat\_gateway\_mode | Outbound internet for private subnets. Each NAT gateway costs about 33 USD/month plus traffic.<br/>  none   - no outbound internet<br/>  single - one shared NAT (cheap, but a single AZ failure cuts outbound traffic)<br/>  per\_az - one per AZ (highly available) | `string` | `"none"` | no |
| private\_subnet\_tags | Extra tags for private subnets. | `map(string)` | `{}` | no |
| public\_subnet\_tags | Extra tags for public subnets. EKS finds subnets for load balancers by tag, see examples/11-eks. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| availability\_zones | AZs in use, in the same order as the subnet lists. |
| cidr\_block | IPv4 range of the VPC. |
| database\_subnet\_ids | Isolated database subnet IDs, one per AZ. |
| nat\_public\_ips | Outbound IPs of the private subnets, for third-party allow lists. |
| private\_subnet\_ids | Private subnet IDs, one per AZ. |
| public\_subnet\_ids | Public subnet IDs, one per AZ. |
| vpc\_id | ID of the VPC. |
<!-- END_TF_DOCS -->
