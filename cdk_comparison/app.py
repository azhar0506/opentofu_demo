#!/usr/bin/env python3
"""
CDK App entry point.

To deploy this you need:
  1. Node.js + npm installed
  2. `npm install -g aws-cdk`
  3. `pip install aws-cdk-lib constructs`
  4. Real AWS credentials configured (no easy local testing)
  5. `cdk bootstrap` to set up the CDK toolkit stack in your AWS account
  6. `cdk deploy` - goes straight to CloudFormation, no preview

Compare with OpenTofu:
  1. Install OpenTofu (one binary, no npm)
  2. docker-compose up -d  (start LocalStack)
  3. tofu init
  4. tofu plan             # <<< See EVERYTHING before it happens
  5. tofu apply
"""

import aws_cdk as cdk
from stack import TaskManagerStack

app = cdk.App()

TaskManagerStack(
    app,
    "TaskManagerStack",
    # To test locally you need CDK Local (https://github.com/localstack/aws-cdk-local)
    # which is a separate wrapper around CDK - not built in.
    # env=cdk.Environment(account="000000000000", region="us-east-1"),
)

app.synth()
