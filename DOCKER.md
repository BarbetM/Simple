# Docker Instructions for Simple Node.js HTTP Server

## Overview
This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Prerequisites
- Docker or Finch installed on your system
- AWS CLI configured (for deployment)

## Building the Docker Image

To build the Docker image locally:

```bash
docker build -t simple-nodejs-app .
```

Or using Finch:
```bash
finch build -t simple-nodejs-app .
```

## Running the Container Locally

### Using Docker
```bash
# Run the container and expose port 3000
docker run -p 3000:3000 simple-nodejs-app

# Run in detached mode (background)
docker run -d -p 3000:3000 --name simple-app simple-nodejs-app

# Stop the container
docker stop simple-app

# Remove the container
docker rm simple-app
```

### Using Finch
```bash
# Run the container and expose port 3000
finch run -p 3000:3000 simple-nodejs-app

# Run in detached mode (background)
finch run -d -p 3000:3000 --name simple-app simple-nodejs-app

# Stop the container
finch stop simple-app

# Remove the container
finch rm simple-app
```

## Testing the Application

Once the container is running, you can test the application:

```bash
# Using curl
curl http://localhost:3000

# Expected response: Hello World!
```

Or open your web browser and navigate to: `http://localhost:3000`

## Environment Variables

The application supports the following environment variables:

- `PORT`: Port number for the server (default: 3000)

Example with custom port:
```bash
docker run -p 8080:8080 -e PORT=8080 simple-nodejs-app
```

## Container Details

- **Base Image**: Amazon Linux 2023
- **Node.js Version**: Latest available in Amazon Linux 2023 repositories
- **Application Port**: 3000 (configurable via PORT environment variable)
- **User**: Non-root user (appuser) for security
- **Working Directory**: /app

## Security Features

- Runs as non-root user (appuser)
- Minimal base image (Amazon Linux 2023)
- Only necessary dependencies installed
- Proper file ownership and permissions

## Troubleshooting

### Container won't start
- Check if port 3000 is already in use: `netstat -tulpn | grep 3000`
- Verify Docker/Finch is running properly
- Check container logs: `docker logs <container-id>`

### Cannot access the application
- Ensure port mapping is correct: `-p 3000:3000`
- Verify the container is running: `docker ps`
- Check if firewall is blocking the port

### Build failures
- Ensure you're in the correct directory with the Dockerfile
- Check internet connectivity for package downloads
- Verify Docker/Finch has sufficient disk space

## Application Architecture

```
┌─────────────────────────────────────┐
│           Docker Container          │
│  ┌─────────────────────────────────┐│
│  │        Amazon Linux 2023       ││
│  │  ┌─────────────────────────────┐││
│  │  │       Node.js Runtime       │││
│  │  │  ┌─────────────────────────┐│││
│  │  │  │   Simple HTTP Server    ││││
│  │  │  │   (index.js)            ││││
│  │  │  │   Port: 3000            ││││
│  │  │  └─────────────────────────┘│││
│  │  └─────────────────────────────┘││
│  └─────────────────────────────────┘│
└─────────────────────────────────────┘
```

## Next Steps

After successfully running the container locally, you can:

1. **Push to ECR**: Push the image to Amazon Elastic Container Registry
2. **Deploy to ECS**: Use the provided CloudFormation template to deploy to Amazon ECS
3. **Set up CI/CD**: Integrate with AWS CodePipeline for automated deployments
## AWS ECS Deployment

### CloudFormation Deployment

The application includes a CloudFormation template for deploying to Amazon ECS. The template is located at:
`cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`

#### Prerequisites for Deployment
- AWS CLI configured with appropriate permissions
- VPC with public subnets
- ECR repository with the Docker image

#### Deployment Command

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test \
  ImageTag=aws_transform_2cfc1 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

#### Parameter Selection Guide

1. **ImageUri**: Your ECR repository URI (format: `account-id.dkr.ecr.region.amazonaws.com/repository-name`)
2. **ImageTag**: The tag of your Docker image (e.g., `latest`, `v1.0.0`, or specific build ID)
3. **VpcId**: Your VPC ID where the ECS service will run
4. **SubnetIds**: Comma-separated list of subnet IDs (use public subnets for internet access)
5. **TaskCpu**: CPU units for the task (256 = 0.25 vCPU) - **Recommended: 256**
6. **TaskMemory**: Memory in MB for the task - **Recommended: 512**

#### Optimal Resource Settings

For this simple Node.js application:
- **TaskCpu**: 256 (0.25 vCPU) - Sufficient for a lightweight HTTP server
- **TaskMemory**: 512 MB - Adequate for Node.js runtime and application

### Terraform Deployment

Terraform configuration files are available in the `terraform/` directory:

```bash
# Initialize Terraform
cd terraform
terraform init

# Plan the deployment
terraform plan

# Apply the configuration
terraform apply
```

### Finding Your AWS Resources

#### VPC ID
```bash
# List all VPCs
aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==`Name`].Value|[0]]' --output table
```

#### Subnet IDs
```bash
# List subnets in a specific VPC
aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID" --query 'Subnets[*].[SubnetId,AvailabilityZone,MapPublicIpOnLaunch]' --output table
```

#### ECR Repository
```bash
# List ECR repositories
aws ecr describe-repositories --query 'repositories[*].[repositoryName,repositoryUri]' --output table
```

### Post-Deployment

After successful deployment, you can:

1. **Access the Application**: The CloudFormation stack outputs will include the Application Load Balancer DNS name
2. **Monitor**: Use CloudWatch to monitor the ECS service and tasks
3. **Scale**: Modify the desired count in the ECS service to scale horizontally
4. **Update**: Deploy new versions by updating the image tag and redeploying

### Cleanup

To remove all resources:

```bash
# CloudFormation
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs

# Terraform
cd terraform
terraform destroy
```