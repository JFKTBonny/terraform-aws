# lambda-api

A Lambda function with a public HTTPS address. You pay per request, so an idle API
costs practically nothing.

```
client -> API Gateway (HTTP API) -> Lambda function -> your AWS services
```

## Usage

```hcl
module "api" {
  source = "../../modules/lambda-api"

  name        = "shop-api"
  source_dir  = "${path.module}/src"
  environment = { TABLE_NAME = aws_dynamodb_table.orders.name }
  policies    = { table = data.aws_iam_policy_document.table.json }
}
```

Runnable: [examples/07-serverless-api](../../examples/07-serverless-api)

## Your code

`handler = "handler.handler"` means the function `handler` in `handler.py`. It receives
every path and method, and does its own routing:

```python
def handler(event, context):
    method = event["requestContext"]["http"]["method"]
    path = event["rawPath"]
    return {"statusCode": 200, "body": f"{method} {path}"}
```

The directory is zipped as it is. Install dependencies into it first, for the arm64
processor the function uses:

```sh
pip install -r requirements.txt -t src/ \
  --platform manylinux2014_aarch64 --python-version 3.13 --only-binary=:all:
```

`boto3` is already included in the Python runtime.

## Good to know

- **The API is open to everyone.** Check credentials in your code or add an API Gateway
  authorizer before doing anything sensitive. Throttling limits abuse but isn't access
  control.
- Requests must finish within 30 seconds.
- The first request after a quiet period is slower (cold start). More `memory_size` also
  means more CPU, which often helps.
- `{"message":"Internal Server Error"}` means the function failed or returned the wrong
  shape. Read the log: `aws logs tail /aws/lambda/NAME --follow`
- The function isn't attached to a VPC, so it can't reach a private database.
- The zip is built while planning. Plan and apply on the same machine, or keep the
  `.build` directory between CI jobs.

## Reference

<!-- BEGIN_TF_DOCS -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| name | Name prefix for every resource in this module. | `string` | n/a | yes |
| source\_dir | Directory with the function code. It is zipped as is, so vendor dependencies into it. | `string` | n/a | yes |
| environment | Environment variables. | `map(string)` | `{}` | no |
| handler | Entry point as file.function. | `string` | `"handler.handler"` | no |
| log\_retention\_days | How long to keep function and access logs. | `number` | `14` | no |
| memory\_size | Memory in MB. CPU scales with it. | `number` | `256` | no |
| policies | IAM policy documents (JSON) for the function, keyed by name. | `map(string)` | `{}` | no |
| runtime | Lambda runtime. | `string` | `"python3.13"` | no |
| throttling\_burst\_limit | Short burst of concurrent requests allowed. | `number` | `100` | no |
| throttling\_rate\_limit | Sustained requests per second. | `number` | `50` | no |
| timeout | Seconds before the function is stopped. HTTP APIs give up after 30. | `number` | `10` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| function\_name | Lambda function name. |
| log\_group\_name | Function log group. Follow it with: aws logs tail NAME --follow |
| url | Public base URL of the API. |
<!-- END_TF_DOCS -->
