# CI with GitHub Actions

| Workflow | Runs | AWS access |
| --- | --- | --- |
| `check.yml` | Every pull request and push to main | None |
| `deploy.yml` | By hand, from the Actions tab | Short-lived, through OIDC |

`check.yml` works as soon as you push this repository.

## Enable deployments

1. In `bootstrap/terraform.tfvars`, fill in `github`:

   ```hcl
   github = {
     subject_prefix = "repo:my-org/my-repo"
     policy_arns    = ["arn:aws:iam::aws:policy/AdministratorAccess"]
   }
   ```

   The stack creates IAM roles, so these roles are effectively administrators.
   Use a separate AWS account for prod if you can.

2. Run `make bootstrap` and commit `live/backend.hcl`.

3. In the GitHub repository settings, create the environments `dev` and `prod`.
   In each, add a variable `AWS_ROLE_ARN` with its ARN from
   `terraform -chdir=bootstrap output github_role_arns`.

4. On `prod`, add required reviewers and allow only the `main` branch. **This is
   the control that protects prod**: the AWS role trusts any run that GitHub lets
   into that environment.

`deploy.yml` assumes `us-east-1`. Change it there if you use another region.

## `Not authorized to perform sts:AssumeRoleWithWebIdentity`

The token's `sub` claim doesn't match the role. Check that the job sets
`environment:`, and that `subject_prefix` has the same capitalisation as the
repository. The claim's format can also be customised per organisation or
repository, in which case `subject_prefix` must follow it.
