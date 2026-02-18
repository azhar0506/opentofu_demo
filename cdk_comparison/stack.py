"""
CDK Equivalent of the OpenTofu Task Manager demo.

This shows the same infrastructure in CDK so the audience can compare.

Run this demo section to highlight:
  1. No `plan` step - `cdk deploy` goes straight to CloudFormation
  2. AWS-only - these imports don't exist for GCP/Azure
  3. Abstractions hide what's actually being created
  4. Debugging failures means reading CloudFormation events, not your code
  5. CDK is maintained by AWS - open to licensing/deprecation risk
  6. No local testing without a separate tool (CDK Local)
"""

# ============================================================
# Notice: Every import is AWS-specific.
# With OpenTofu you write HCL once and swap the provider.
# ============================================================
from aws_cdk import (
    Stack,
    Duration,
    RemovalPolicy,
    aws_lambda as _lambda,
    aws_dynamodb as dynamodb,
    aws_apigateway as apigw,
    aws_s3 as s3,
    aws_ec2 as ec2,
    aws_ecs as ecs,
    aws_iam as iam,
)
from constructs import Construct


class TaskManagerStack(Stack):
    def __init__(self, scope: Construct, construct_id: str, **kwargs) -> None:
        super().__init__(scope, construct_id, **kwargs)

        # --------------------------------------------------------
        # VPC
        # CDK creates ~30 resources behind this one line.
        # You won't know what they are until AFTER deploy.
        # OpenTofu's `plan` shows every resource before creation.
        # --------------------------------------------------------
        vpc = ec2.Vpc(
            self,
            "TaskVpc",
            max_azs=2,
            nat_gateways=1,  # $32/month - CDK enables this by default!
        )

        # --------------------------------------------------------
        # S3 Bucket for artifacts
        # --------------------------------------------------------
        artifact_bucket = s3.Bucket(
            self,
            "ArtifactBucket",
            versioned=True,
            encryption=s3.BucketEncryption.S3_MANAGED,
            block_public_access=s3.BlockPublicAccess.BLOCK_ALL,
            removal_policy=RemovalPolicy.DESTROY,
        )

        # --------------------------------------------------------
        # DynamoDB Table
        # --------------------------------------------------------
        table = dynamodb.Table(
            self,
            "TasksTable",
            partition_key=dynamodb.Attribute(
                name="id",
                type=dynamodb.AttributeType.STRING,
            ),
            billing_mode=dynamodb.BillingMode.PAY_PER_REQUEST,
            point_in_time_recovery=True,
        )

        # --------------------------------------------------------
        # Lambda Function
        # CDK does NOT show you what will change before deploying.
        # `cdk diff` exists but is not the default - easy to skip.
        # --------------------------------------------------------
        fn = _lambda.Function(
            self,
            "TasksHandler",
            runtime=_lambda.Runtime.PYTHON_3_11,
            code=_lambda.Code.from_asset("../src/lambda"),
            handler="handler.handler",
            memory_size=256,
            timeout=Duration.seconds(30),
            vpc=vpc,
            environment={
                "TABLE_NAME": table.table_name,
            },
        )

        table.grant_read_write_data(fn)

        # --------------------------------------------------------
        # API Gateway (REST API - v1, because v2 HTTP API
        # in CDK has less community documentation)
        # --------------------------------------------------------
        api = apigw.RestApi(
            self,
            "TasksApi",
            rest_api_name="TaskManagerAPI",
            default_cors_preflight_options=apigw.CorsOptions(
                allow_origins=apigw.Cors.ALL_ORIGINS,
                allow_methods=apigw.Cors.ALL_METHODS,
            ),
        )

        lambda_integration = apigw.LambdaIntegration(fn)

        tasks_resource = api.root.add_resource("tasks")
        tasks_resource.add_method("GET", lambda_integration)
        tasks_resource.add_method("POST", lambda_integration)

        task_id_resource = tasks_resource.add_resource("{id}")
        task_id_resource.add_method("GET", lambda_integration)
        task_id_resource.add_method("DELETE", lambda_integration)

        # --------------------------------------------------------
        # ECS Cluster
        # --------------------------------------------------------
        cluster = ecs.Cluster(self, "TaskCluster", vpc=vpc)

        task_role = iam.Role(
            self,
            "EcsTaskRole",
            assumed_by=iam.ServicePrincipal("ecs-tasks.amazonaws.com"),
        )

        task_definition = ecs.FargateTaskDefinition(
            self,
            "WorkerTask",
            cpu=256,
            memory_limit_mib=512,
            task_role=task_role,
        )

        task_definition.add_container(
            "worker",
            image=ecs.ContainerImage.from_registry(
                "public.ecr.aws/amazonlinux/amazonlinux:latest"
            ),
            environment={
                "TABLE_NAME": table.table_name,
            },
            logging=ecs.LogDrivers.aws_logs(stream_prefix="ecs"),
        )

        ecs.FargateService(
            self,
            "WorkerService",
            cluster=cluster,
            task_definition=task_definition,
            desired_count=1,
        )
