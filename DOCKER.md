# Docker Instructions for Simple Node.js Server

This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Prerequisites

- Docker or compatible container runtime (like Finch)
- AWS CLI (for deployment)

## Building the Docker Image

To build the Docker image locally:

```bash
docker build -t simple-node-server .
```

## Running the Container Locally

### Using Docker

```bash
# Run the container and expose port 3000
docker run -p 3000:3000 simple-node-server
```

### Using Finch (AWS alternative to Docker)

```bash
# Build with Finch
finch build -t simple-node-server .

# Run with Finch
finch run -p 3000:3000 simple-node-server
```

## Testing the Application

Once the container is running, you can test it by:

1. **Using curl:**
   ```bash
   curl http://localhost:3000
   ```

2. **Using a web browser:**
   Navigate to `http://localhost:3000`

3. **Expected response:**
   ```
   Hello World!
   ```

## Container Configuration

- **Base Image**: Amazon Linux 2023
- **Node.js Version**: Latest available in Amazon Linux 2023 repositories
- **Application Port**: 3000
- **User**: Non-root user (appuser) for security
- **Working Directory**: /app

## Environment Variables

The application supports the following environment variable:

- `PORT`: Override the default port (3000)
  ```bash
  docker run -p 8080:8080 -e PORT=8080 simple-node-server
  ```

## Security Features

- Runs as non-root user (appuser)
- Minimal base image (Amazon Linux 2023)
- No unnecessary packages installed
- Proper file ownership and permissions

## Troubleshooting

### Container won't start
- Check if port 3000 is already in use on your host
- Verify the Docker image was built successfully
- Check container logs: `docker logs <container-id>`

### Can't access the application
- Ensure port mapping is correct: `-p 3000:3000`
- Verify the container is running: `docker ps`
- Check if firewall is blocking the port

### Build failures
- Ensure you're in the correct directory with the Dockerfile
- Check internet connectivity for package downloads
- Verify Docker daemon is running

## File Structure

```
.
├── Dockerfile          # Container definition
├── .dockerignore       # Files to exclude from build context
├── index.js            # Main application file (modified for containers)
├── readme.md           # Application documentation
└── DOCKER.md           # This file
```

## Next Steps

After successfully running the container locally, you can:

1. Push the image to Amazon ECR
2. Deploy to Amazon ECS using the provided CloudFormation template
3. Set up CI/CD pipelines for automated deployments
## AWS ECS Deployment

### CloudFormation Template

A CloudFormation template has been generated to deploy this application to Amazon ECS. The template is located at:
`cloudformation-templates/simple-node-server-ecs-infrastructure.json`

### Deployment Instructions

#### Prerequisites for ECS Deployment

1. **AWS CLI configured** with appropriate permissions
2. **Docker image pushed to ECR** (see ECR Push section below)
3. **VPC and Subnets** available in your AWS account
4. **IAM permissions** for CloudFormation, ECS, and ECR

#### Deploy with CloudFormation

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-node-server-ecs-infrastructure.json \
  --stack-name simple-node-server-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_df3c8 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

#### Parameter Selection Guide

**Required Parameters:**
- `ImageUri`: Your ECR repository URI (format: `account-id.dkr.ecr.region.amazonaws.com/repository-name`)
- `ImageTag`: The tag of your Docker image (e.g., `latest`, `v1.0.0`, or `aws_transform_df3c8`)
- `VpcId`: The VPC ID where you want to deploy the ECS service
- `SubnetIds`: Comma-separated list of subnet IDs (use public subnets for internet access)

**Optional Parameters (with recommended values):**
- `TaskCpu`: CPU units for the task (recommended: `256` for this lightweight app)
- `TaskMemory`: Memory in MB for the task (recommended: `512` for this simple Node.js app)

#### How to Find Your Parameters

1. **Find your VPC ID:**
   ```bash
   aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==`Name`].Value|[0]]' --output table
   ```

2. **Find your Subnet IDs:**
   ```bash
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID" --query 'Subnets[*].[SubnetId,AvailabilityZone,MapPublicIpOnLaunch]' --output table
   ```

3. **Find your ECR Repository URI:**
   ```bash
   aws ecr describe-repositories --repository-names matt-simple --query 'repositories[0].repositoryUri' --output text
   ```

#### Optimal Resource Configuration

For this simple Node.js application, the recommended resource allocation is:

- **TaskCpu**: `256` (0.25 vCPU) - Sufficient for a lightweight HTTP server
- **TaskMemory**: `512` MB - Adequate for Node.js runtime and application

These values provide good performance while keeping costs low. You can adjust based on your specific requirements:

- **For higher traffic**: Increase to TaskCpu=512, TaskMemory=1024
- **For development/testing**: Keep at TaskCpu=256, TaskMemory=512
- **For production with load balancing**: Consider TaskCpu=512, TaskMemory=1024

#### Deployment Verification

After deployment, verify your service is running:

```bash
# Check stack status
aws cloudformation describe-stacks --stack-name simple-node-server-ecs --query 'Stacks[0].StackStatus'

# Get the Application Load Balancer DNS name
aws cloudformation describe-stacks --stack-name simple-node-server-ecs --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' --output text

# Test the deployed application
curl http://YOUR_ALB_DNS_NAME
```

#### Clean Up

To remove all resources created by the CloudFormation stack:

```bash
aws cloudformation delete-stack --stack-name simple-node-server-ecs
```

### ECR Push Instructions

Before deploying to ECS, you need to push your Docker image to Amazon ECR:

```bash
# Get login token and authenticate Docker client to your registry
aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin 516268691411.dkr.ecr.us-west-2.amazonaws.com

# Tag your image for ECR
docker tag simple-node-server:latest 516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple:aws_transform_df3c8

# Push the image to ECR
docker push 516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple:aws_transform_df3c8
```

### Architecture Overview

The CloudFormation template creates:

- **ECS Cluster**: Container orchestration platform
- **ECS Service**: Manages running tasks and desired count
- **ECS Task Definition**: Defines container configuration
- **Application Load Balancer**: Distributes traffic to containers
- **Security Groups**: Controls network access
- **IAM Roles**: Provides necessary permissions for ECS tasks
- **CloudWatch Log Group**: Centralized logging for containers

This architecture provides high availability, scalability, and proper security for your containerized Node.js application.