# terraform-aws-modules/dynamodb-table: orders per customer, searchable by status,
# with old items expiring. Pay per request: ~0 USD when idle.

module "orders" {
  source  = "terraform-aws-modules/dynamodb-table/aws"
  version = "~> 5.0"

  name         = "${var.name}-orders"
  billing_mode = "PAY_PER_REQUEST"

  hash_key  = "customer_id"
  range_key = "order_id"

  # Only attributes used in a key or index. Everything else needs no declaration.
  attributes = [
    { name = "customer_id", type = "S" }, # S string, N number, B binary
    { name = "order_id", type = "S" },
    { name = "status", type = "S" },
    { name = "created_at", type = "N" },
  ]

  # "All open orders, newest first" without reading the whole table.
  global_secondary_indexes = [{
    name            = "by-status"
    hash_key        = "status"
    range_key       = "created_at"
    projection_type = "ALL"
  }]

  # Items are deleted after the Unix time in this attribute.
  ttl_enabled        = true
  ttl_attribute_name = "expires_at"

  # Restore to any second of the last 35 days. Billed by table size.
  point_in_time_recovery_enabled = true

  # AWS always encrypts. This uses the aws/dynamodb KMS key, visible in CloudTrail.
  server_side_encryption_enabled = true

  # Set to true for real data.
  deletion_protection_enabled = false
}

output "table_name" {
  value = module.orders.dynamodb_table_id
}

output "table_arn" {
  value = module.orders.dynamodb_table_arn
}
