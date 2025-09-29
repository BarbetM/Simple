# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Application Overview

- **Application Type**: Simple Node.js HTTP Server
- **Port**: 3000
- **Response**: Returns "Hello World!" for all HTTP requests
- **Base Image**: Amazon Linux 2023
- **Runtime**: Node.js (latest available in Amazon Linux 2023)

## Prerequisites

- Docker or compatible container runtime (e.g., Finch, Podman)
- AWS CLI (for deployment)

## Building the Docker Image

To build the Docker image locally:

```bash
# Build the image
docker build -t simple-node-app .

# Or using finch
finch build -t simple-node-app .
```

## Running the Container Locally

### Basic Run Command

```bash
# Run the container
docker run -d -p 3000:3000 --name simple-node-server simple-node-app

# Or using finch
finch run -d -p 3000:3000 --name simple-node-server simple-node-app
```

### Run with Custom Port Mapping

```bash
# Run on a different host port (e.g., 8080)
docker run -d -p 8080:3000 --name simple-node-server simple-node-app
```

### Run in Interactive Mode (for debugging)

```bash
# Run interactively to see logs
docker run -p 3000:3000 --name simple-node-server simple-node-app

# Run with shell access
docker run -it --entrypoint /bin/bash simple-node-app
```

## Testing the Application

Once the container is running, test the application:

```bash
# Test with curl
curl http://localhost:3000

# Expected response: Hello World!

# Test with browser
# Open http://localhost:3000 in your web browser
```

## Container Management

### View Running Containers

```bash
docker ps
```

### View Container Logs

```bash
docker logs simple-node-server

# Follow logs in real-time
docker logs -f simple-node-server
```

### Stop the Container

```bash
docker stop simple-node-server
```

### Remove the Container

```bash
docker rm simple-node-server
```

### Health Check

The container includes a built-in health check that runs every 30 seconds:

```bash
# Check container health status
docker inspect --format='{{.State.Health.Status}}' simple-node-server
```

## Container Specifications

- **Base Image**: `public.ecr.aws/amazonlinux/amazonlinux:2023`
- **Working Directory**: `/app`
- **User**: `appuser` (non-root for security)
- **Exposed Port**: `3000`
- **Health Check**: Node.js-based HTTP request every 30 seconds
- **Start Command**: `node index.js`

## Security Features

- ✅ Runs as non-root user (`appuser`)
- ✅ Minimal base image (Amazon Linux 2023)
- ✅ Only necessary packages installed
- ✅ Health check for monitoring
- ✅ Proper file ownership and permissions

## Troubleshooting

### Container Won't Start

1. Check if port 3000 is already in use:
   ```bash
   lsof -i :3000
   ```

2. Check container logs:
   ```bash
   docker logs simple-node-server
   ```

### Application Not Accessible

1. Verify port mapping:
   ```bash
   docker port simple-node-server
   ```

2. Check if container is running:
   ```bash
   docker ps
   ```

3. Test from inside the container:
   ```bash
   docker exec -it simple-node-server node -e "
   const http = require('http');
   const req = http.request({hostname: 'localhost', port: 3000}, (res) => {
     console.log('Status:', res.statusCode);
   });
   req.end();
   "
   ```

### Health Check Failing

Check health check status:
```bash
docker inspect --format='{{json .State.Health}}' simple-node-server | jq
```

## Environment Variables

The application supports the following environment variables:

- `PORT`: Override the default port (3000)

Example with custom port:
```bash
docker run -d -p 8080:8080 -e PORT=8080 --name simple-node-server simple-node-app
```

## Development

### Rebuilding After Changes

```bash
# Stop and remove existing container
docker stop simple-node-server
docker rm simple-node-server

# Rebuild image
docker build -t simple-node-app .

# Run new container
docker run -d -p 3000:3000 --name simple-node-server simple-node-app
```

### Volume Mounting for Development

```bash
# Mount source code for live development (not recommended for production)
docker run -d -p 3000:3000 -v $(pwd):/app --name simple-node-server simple-node-app
```

## Production Considerations

1. **Resource Limits**: Set appropriate CPU and memory limits
   ```bash
   docker run -d -p 3000:3000 --memory="256m" --cpus="0.5" simple-node-app
   ```

2. **Restart Policy**: Use restart policies for production
   ```bash
   docker run -d -p 3000:3000 --restart=unless-stopped simple-node-app
   ```

3. **Logging**: Configure proper logging drivers
   ```bash
   docker run -d -p 3000:3000 --log-driver=json-file --log-opt max-size=10m simple-node-app
   ```

4. **Monitoring**: Use the built-in health check for monitoring and alerting

## Next Steps

For production deployment, consider:
- Using AWS ECS with the provided CloudFormation template
- Setting up load balancing
- Implementing proper monitoring and alerting
- Using AWS ECR for image storage
- Setting up CI/CD pipelines
## AWS ECS Deployment

### CloudFormation Template

A CloudFormation template has been generated for deploying this application to AWS ECS. The template is located at:
`cloudformation-templates/simple-node-app-ecs-infrastructure.json`

### Prerequisites for Deployment

1. **AWS CLI** configured with appropriate permissions
2. **Docker image** pushed to Amazon ECR
3. **VPC and Subnets** available in your AWS account
4. **IAM permissions** for CloudFormation, ECS, ECR, and related services

### Deployment Command

Deploy the application to AWS ECS using the following command:

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-node-app-ecs-infrastructure.json \
  --stack-name simple-node-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_55e6c \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=512 \
  TaskMemory=1024
```

### Parameter Selection Guide

#### Required Parameters

1. **ImageUri**: Your ECR repository URI
   - Format: `{account-id}.dkr.ecr.{region}.amazonaws.com/{repository-name}`
   - Example: `516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple`
   - Find this in AWS ECR console or use: `aws ecr describe-repositories --repository-names matt-simple`

2. **ImageTag**: Docker image tag
   - Use a specific tag like `aws_transform_55e6c` or `latest`
   - Recommended: Use specific tags for production deployments

3. **VpcId**: Your VPC ID where ECS will run
   - Find in AWS VPC console or use: `aws ec2 describe-vpcs --query 'Vpcs[0].VpcId' --output text`
   - Format: `vpc-xxxxxxxxx`

4. **SubnetIds**: Comma-separated list of subnet IDs
   - Use private subnets for better security
   - Ensure subnets are in different AZs for high availability
   - Find in AWS VPC console or use: `aws ec2 describe-subnets --filters "Name=vpc-id,Values=vpc-12345678" --query 'Subnets[*].SubnetId' --output text`
   - Format: `subnet-123,subnet-456`

#### Optional Parameters (with optimal values)

5. **TaskCpu**: CPU units for the ECS task
   - **Recommended**: `512` (0.5 vCPU)
   - Options: 256, 512, 1024, 2048, 4096
   - For this simple Node.js app, 512 is optimal

6. **TaskMemory**: Memory in MB for the ECS task
   - **Recommended**: `1024` (1 GB)
   - Must be compatible with CPU selection
   - For 512 CPU: 1024-4096 MB available
   - For this simple Node.js app, 1024 MB is optimal

### Finding Your AWS Parameters

#### Get VPC ID
```bash
# Get default VPC
aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query 'Vpcs[0].VpcId' --output text

# List all VPCs
aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==`Name`].Value|[0]]' --output table
```

#### Get Subnet IDs
```bash
# Get subnets in a specific VPC
aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID" --query 'Subnets[*].[SubnetId,AvailabilityZone,CidrBlock]' --output table

# Get private subnets only
aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID" "Name=tag:Name,Values=*private*" --query 'Subnets[*].SubnetId' --output text
```

#### Get ECR Repository URI
```bash
# Get repository URI
aws ecr describe-repositories --repository-names matt-simple --query 'repositories[0].repositoryUri' --output text
```

### Complete Deployment Example

```bash
# Step 1: Get your parameters
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query 'Vpcs[0].VpcId' --output text)
SUBNET_IDS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --query 'Subnets[0:2].SubnetId' --output text | tr '\t' ',')
ECR_URI=$(aws ecr describe-repositories --repository-names matt-simple --query 'repositories[0].repositoryUri' --output text)

# Step 2: Deploy the stack
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-node-app-ecs-infrastructure.json \
  --stack-name simple-node-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=$ECR_URI \
  ImageTag=aws_transform_55e6c \
  VpcId=$VPC_ID \
  SubnetIds=$SUBNET_IDS \
  TaskCpu=512 \
  TaskMemory=1024
```

### Post-Deployment

After successful deployment, you can:

1. **Check stack status**:
   ```bash
   aws cloudformation describe-stacks --stack-name simple-node-app-ecs --query 'Stacks[0].StackStatus'
   ```

2. **Get service endpoint**:
   ```bash
   aws cloudformation describe-stacks --stack-name simple-node-app-ecs --query 'Stacks[0].Outputs[?OutputKey==`ServiceUrl`].OutputValue' --output text
   ```

3. **Monitor ECS service**:
   ```bash
   aws ecs describe-services --cluster simple-node-app-cluster --services simple-node-app-service
   ```

### Cleanup

To remove the deployed resources:

```bash
aws cloudformation delete-stack --stack-name simple-node-app-ecs
```

### Troubleshooting Deployment

1. **Check CloudFormation events**:
   ```bash
   aws cloudformation describe-stack-events --stack-name simple-node-app-ecs --query 'StackEvents[*].[Timestamp,ResourceStatus,ResourceStatusReason]' --output table
   ```

2. **Check ECS task logs**:
   ```bash
   # Get task ARN
   TASK_ARN=$(aws ecs list-tasks --cluster simple-node-app-cluster --service-name simple-node-app-service --query 'taskArns[0]' --output text)
   
   # View logs (if CloudWatch logging is enabled)
   aws logs get-log-events --log-group-name /ecs/simple-node-app --log-stream-name ecs/simple-node-app/$TASK_ARN
   ```

3. **Common issues**:
   - **Image not found**: Ensure the ECR image URI and tag are correct
   - **Subnet issues**: Ensure subnets have internet access (via NAT Gateway for private subnets)
   - **Security group**: Check if the security group allows traffic on port 3000
   - **IAM permissions**: Ensure the execution role has proper permissions