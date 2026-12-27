output "url" {
  description = "Public base URL of the API."
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "function_name" {
  description = "Lambda function name."
  value       = aws_lambda_function.this.function_name
}

output "log_group_name" {
  description = "Function log group. Follow it with: aws logs tail NAME --follow"
  value       = aws_cloudwatch_log_group.function.name
}
