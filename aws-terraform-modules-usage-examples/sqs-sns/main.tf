# terraform-aws-modules/sns and /sqs: one topic copies each message to two queues.
# Messages that keep failing end up in a dead-letter queue. ~0 USD.
#
#   aws sns publish --topic-arn "$(terraform output -raw topic_arn)" --message '{"order":1}' \
#     --message-attributes '{"type":{"DataType":"String","StringValue":"created"}}'

locals {
  # Queue name => the message types it wants (empty: all of them).
  queues = {
    billing = ["created"]
    audit   = []
  }
}

# Encrypted with the free AWS-managed key. Your own key (see ../kms) costs 1 USD/month
# and is needed when other AWS services or accounts publish to the topic.
#trivy:ignore:AWS-0136
module "topic" {
  source  = "terraform-aws-modules/sns/aws"
  version = "~> 7.0"

  name              = var.name
  kms_master_key_id = "alias/aws/sns"

  subscriptions = {
    for name, types in local.queues : name => {
      protocol             = "sqs"
      endpoint             = module.queue[name].queue_arn
      raw_message_delivery = true # the message itself, without the SNS envelope
      filter_policy        = length(types) > 0 ? jsonencode({ type = types }) : null
    }
  }
}

module "queue" {
  source   = "terraform-aws-modules/sqs/aws"
  version  = "~> 5.0"
  for_each = local.queues

  name = "${var.name}-${each.key}"

  # Longer than your consumer needs, or messages get processed twice.
  visibility_timeout_seconds = 60
  receive_wait_time_seconds  = 20 # long polling: fewer empty, billed requests

  # After 5 failed attempts a message moves to the dead-letter queue.
  create_dlq                    = true
  redrive_policy                = { maxReceiveCount = 5 }
  dlq_message_retention_seconds = 1209600 # 14 days, the maximum

  # Let the topic, and only this topic, deliver here.
  create_queue_policy = true
  queue_policy_statements = {
    sns = {
      actions = ["sqs:SendMessage"]
      principals = [{
        type        = "Service"
        identifiers = ["sns.amazonaws.com"]
      }]
      condition = [{
        test     = "ArnEquals"
        variable = "aws:SourceArn"
        values   = [module.topic.topic_arn]
      }]
    }
  }
}

output "topic_arn" {
  value = module.topic.topic_arn
}

output "queue_urls" {
  value = { for name, q in module.queue : name => q.queue_url }
}

output "dead_letter_queue_urls" {
  value = { for name, q in module.queue : name => q.dead_letter_queue_url }
}
