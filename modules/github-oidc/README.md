# github-oidc

Lets GitHub Actions work in your AWS account without stored access keys. Each job gets
credentials that expire by themselves, so there is no key to leak or rotate.

## How it works

1. GitHub gives the job a signed token saying which repository, branch or environment
   it runs for.
2. The job presents the token to AWS.
3. AWS checks the signature and compares the token's `sub` claim with the role's
   `subjects`. On a match it returns temporary credentials.

## Usage

```hcl
module "github" {
  source = "../../modules/github-oidc"

  roles = {
    shop-deploy = {
      subjects    = ["repo:my-org/shop:environment:prod"]
      policy_arns = ["arn:aws:iam::aws:policy/PowerUserAccess"]
    }
  }
}
```

In the workflow:

```yaml
permissions:
  id-token: write
  contents: read

jobs:
  deploy:
    environment: prod
    runs-on: ubuntu-latest
    steps:
      - uses: aws-actions/configure-aws-credentials@v6
        with:
          role-to-assume: arn:aws:iam::123456789012:role/shop-deploy
          aws-region: us-east-1
```

Used by [bootstrap](../../bootstrap). Full setup: [docs/ci.md](../../docs/ci.md)

## Writing subjects

| Subject | Who may use the role |
| --- | --- |
| `repo:my-org/shop:environment:prod` | Jobs in the `prod` environment. Best for deployments, because GitHub can require a reviewer |
| `repo:my-org/shop:ref:refs/heads/main` | Runs on `main`, when the job has no environment |
| `repo:my-org/shop:pull_request` | Pull requests. Read-only roles only |
| `repo:my-org/shop:*` | Everything in the repository, including any branch. Avoid for deployments |

The module rejects wildcards in the organisation or repository name, since those would
let strangers in.

## Good to know

- An account can have only one GitHub provider. If creation fails because it already
  exists, set `create_provider = false`.
- `Not authorized to perform sts:AssumeRoleWithWebIdentity` means that the subject
  doesn't match. Capital letters count, and a job with `environment:` sends the
  environment form instead of the branch form.
- A role that can create IAM roles is effectively an administrator. Protect it like one.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| roles | Roles to create, keyed by role name.<br/>  subjects    - who may assume it, e.g. "repo:my-org/my-repo:environment:prod"<br/>  policy\_arns - managed policies to attach | <pre>map(object({<br/>    subjects    = list(string)<br/>    policy_arns = list(string)<br/>  }))</pre> | n/a | yes |
| create\_provider | Set to false if this account already has the GitHub OIDC provider. | `bool` | `true` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| role\_arns | Role ARNs by role name, for role-to-assume in aws-actions/configure-aws-credentials. |
<!-- END_TF_DOCS -->
