"""Counts visits per path. boto3 is included in the Lambda Python runtime."""

import json
import os

import boto3

# Created once per container and reused between invocations.
table = boto3.resource("dynamodb").Table(os.environ["TABLE_NAME"])


def handler(event, context):
    path = event["rawPath"]

    # ADD is atomic, so concurrent requests never lose a count.
    result = table.update_item(
        Key={"path": path},
        UpdateExpression="ADD visits :one",
        ExpressionAttributeValues={":one": 1},
        ReturnValues="UPDATED_NEW",
    )

    return {
        "statusCode": 200,
        "headers": {"content-type": "application/json"},
        "body": json.dumps({"path": path, "visits": int(result["Attributes"]["visits"])}),
    }
