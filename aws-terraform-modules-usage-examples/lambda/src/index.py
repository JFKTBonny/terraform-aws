import json
import os


def handler(event, context):
    print(json.dumps(event))
    return {"statusCode": 200, "body": f"Hello from {os.environ['STAGE']}\n"}
