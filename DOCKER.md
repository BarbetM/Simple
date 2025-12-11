# Docker Instructions for Simple Node.js Application

This document provides instructions for building, running, and deploying the containerized Simple Node.js application.

## Prerequisites

- Docker installed on your system
- AWS CLI configured (for ECR deployment)

## Building the Docker Image

To build the Docker image locally:

```bash
docker build -t simple-nodejs-app .
```

## Running the Container Locally

To run the container on your local machine:

```bash
docker run -d -p 3000:3000 --name simple-nodejs simple-nodejs-app
```

### Accessing the Application

Once the container is running, you can access the application at:
- **URL:** http://localhost:3000
- **Expected Response:** "Hello World!"

### Testing with curl

```bash
curl http://localhost:3000
```

### Viewing Container Logs

```bash
docker logs simple-nodejs
```

### Stopping the Container

```bash
docker stop simple-nodejs
```

### Removing the Container

```bash
docker rm simple-nodejs
```

## Container Details

- **Base Image:** public.ecr.aws/amazonlinux/amazonlinux:2023
- **Node.js Version:** 18.20.8
- **Application Port:** 3000
- **User:** appuser (non-root)
- **Working Directory:** /app
- **Entry Point:** node index.js

## Security Features

- ✅ Runs as non-root user (appuser)
- ✅ Minimal base image (Amazon Linux 2023)
- ✅ Only necessary dependencies installed
- ✅ .dockerignore to reduce build context

## Application Changes for Containerization

The following change was made to the original application to support containerization:

- **Hostname:** Changed from `127.0.0.1` to `0.0.0.0` to allow external connections to the container

## Troubleshooting

### Port Already in Use

If you get an error that port 3000 is already in use:

```bash
# Use a different host port
docker run -d -p 8080:3000 --name simple-nodejs simple-nodejs-app

# Access at http://localhost:8080
```

### Container Exits Immediately

Check the logs to see what went wrong:

```bash
docker logs simple-nodejs
```

### Permission Issues

The application runs as a non-root user (appuser) for security. If you encounter permission issues, verify that all files have the correct ownership in the Dockerfile.

## Deploying to AWS ECS

### CloudFormation Deployment

CloudFormation and Terraform templates have been generated in the `cloudformation-templates/` and `terraform/` directories.

#### Prerequisites for ECS Deployment

1. **AWS CLI** configured with appropriate credentials
2. **Existing VPC** with private subnets (and public subnets if enabling public access)
3. **Container image** pushed to Amazon ECR
4. **Route table IDs** for your private subnets (required for ECR access via S3 Gateway endpoint)

#### Step 1: Push Image to ECR

First, push your Docker image to Amazon ECR:

```bash
# Authenticate Docker to ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com

# Tag your image
docker tag simple-nodejs-app:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs:latest

# Push to ECR
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs:latest
```

#### Step 2: Update Parameters

Edit `cloudformation-templates/parameters.json` with your AWS environment details:

```json
[
  {
    "ParameterKey": "AppName",
    "ParameterValue": "simple-nodejs"
  },
  {
    "ParameterKey": "ImageUri",
    "ParameterValue": "<account-id>.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs"
  },
  {
    "ParameterKey": "ImageTag",
    "ParameterValue": "latest"
  },
  {
    "ParameterKey": "VpcId",
    "ParameterValue": "vpc-xxxxxxxxx"
  },
  {
    "ParameterKey": "PrivateSubnetIds",
    "ParameterValue": "subnet-xxxxx,subnet-yyyyy"
  },
  {
    "ParameterKey": "RouteTableIds",
    "ParameterValue": "rtb-xxxxx,rtb-yyyyy"
  },
  {
    "ParameterKey": "TaskCpu",
    "ParameterValue": "256"
  },
  {
    "ParameterKey": "TaskMemory",
    "ParameterValue": "512"
  }
]
```

**How to find these parameters:**

- **VpcId**: `aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==\`Name\`].Value|[0]]' --output table`
- **PrivateSubnetIds**: `aws ec2 describe-subnets --filters "Name=vpc-id,Values=<vpc-id>" --query 'Subnets[?MapPublicIpOnLaunch==\`false\`].[SubnetId,AvailabilityZone]' --output table`
- **RouteTableIds**: `aws ec2 describe-route-tables --filters "Name=vpc-id,Values=<vpc-id>" --query 'RouteTables[*].[RouteTableId,Associations[0].SubnetId]' --output table`

**Recommended TaskCpu and TaskMemory values for this application:**
- **TaskCpu**: `256` (0.25 vCPU) - Sufficient for this lightweight Node.js application
- **TaskMemory**: `512` MB - Adequate memory for the simple HTTP server

For higher traffic or production workloads, consider:
- **TaskCpu**: `512` (0.5 vCPU) or `1024` (1 vCPU)
- **TaskMemory**: `1024` MB or `2048` MB

#### Step 3: Deploy with CloudFormation

```bash
# Navigate to the cloudformation-templates directory
cd cloudformation-templates

# Deploy the stack
aws cloudformation create-stack \
  --stack-name simple-nodejs-ecs \
  --template-body file://simple-nodejs-ecs-infrastructure.json \
  --parameters file://parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1
```

#### Step 4: Monitor Deployment

```bash
# Check stack status
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-ecs \
  --query 'Stacks[0].StackStatus' \
  --output text

# Watch stack events
aws cloudformation describe-stack-events \
  --stack-name simple-nodejs-ecs \
  --max-items 10
```

#### Step 5: Access Your Application

By default, the application is deployed privately (no public load balancer). To access it:

**Option 1: Via VPC Resources**
- Access from EC2 instances in the same VPC
- Use VPN or AWS Direct Connect

**Option 2: Enable Public Access** (Optional)
Update parameters.json to include:
```json
{
  "ParameterKey": "CreateALB",
  "ParameterValue": "true"
},
{
  "ParameterKey": "EnableALBPublicAccess",
  "ParameterValue": "true"
},
{
  "ParameterKey": "PublicSubnetIds",
  "ParameterValue": "subnet-xxxxx,subnet-yyyyy"
}
```

Then get the Load Balancer DNS:
```bash
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text
```

### Terraform Deployment

Alternatively, you can use Terraform for deployment. See `terraform/README.md` for detailed instructions.

### Cleanup

To remove the ECS infrastructure:

```bash
aws cloudformation delete-stack --stack-name simple-nodejs-ecs
```

## Next Steps

After deploying to ECS, you can:
1. Set up CI/CD pipelines for automated deployments
2. Configure auto-scaling based on CPU/memory metrics
3. Add custom domain with Route 53
4. Implement blue/green deployments
5. Set up CloudWatch alarms for monitoring
