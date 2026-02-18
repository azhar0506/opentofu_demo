"""
Task Manager Lambda Handler
CRUD operations on DynamoDB for the Task Manager API demo.

Supports both:
  - API Gateway REST API v1 (LocalStack Community / real AWS)
  - API Gateway HTTP API v2 (real AWS / LocalStack Pro)
"""

import json
import os
import uuid
from datetime import datetime, timezone

import boto3

# LocalStack 4.x injects AWS_ENDPOINT_URL automatically into Lambda containers.
# boto3 respects this env var natively, so no custom endpoint_url needed.
# On real AWS the variable is absent and boto3 uses the live AWS endpoint.
dynamodb = boto3.resource("dynamodb")

table = dynamodb.Table(os.environ["TABLE_NAME"])


def handler(event, context):
    """Route incoming API Gateway requests (v1 REST or v2 HTTP API)."""
    # API Gateway v2 (HTTP API) uses requestContext.http.*
    # API Gateway v1 (REST API) uses httpMethod + path directly
    if "requestContext" in event and "http" in event.get("requestContext", {}):
        method = event["requestContext"]["http"]["method"]
        path = event["rawPath"]
    else:
        method = event["httpMethod"]
        path = event["path"]

    try:
        if method == "GET" and path in ("/tasks", "/tasks/"):
            return list_tasks()

        if method == "POST" and path in ("/tasks", "/tasks/"):
            body = json.loads(event.get("body") or "{}")
            return create_task(body)

        if method == "GET" and path.startswith("/tasks/"):
            task_id = path.rstrip("/").split("/")[-1]
            return get_task(task_id)

        if method == "DELETE" and path.startswith("/tasks/"):
            task_id = path.rstrip("/").split("/")[-1]
            return delete_task(task_id)

        return _response(404, {"error": "Route not found"})

    except Exception as exc:  # noqa: BLE001
        print(f"Unhandled error: {exc}")
        return _response(500, {"error": "Internal server error"})


def list_tasks():
    result = table.scan()
    return _response(200, result.get("Items", []))


def create_task(body):
    if not body.get("title"):
        return _response(400, {"error": "'title' is required"})

    task = {
        "id": str(uuid.uuid4()),
        "title": body["title"],
        "description": body.get("description", ""),
        "status": body.get("status", "pending"),
        "created_at": datetime.now(timezone.utc).isoformat(),
    }
    table.put_item(Item=task)
    return _response(201, task)


def get_task(task_id):
    result = table.get_item(Key={"id": task_id})
    item = result.get("Item")
    if not item:
        return _response(404, {"error": f"Task '{task_id}' not found"})
    return _response(200, item)


def delete_task(task_id):
    table.delete_item(Key={"id": task_id})
    return _response(204, None)


def _response(status_code, body):
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body) if body is not None else "",
    }
