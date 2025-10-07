# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Application Overview

- **Application Type**: Simple Node.js HTTP Server
- **Port**: 3000
- **Response**: Returns "Hello World!" for all HTTP requests
- **Base Image**: Amazon Linux 2023
- **Runtime**: Node.js (latest available in Amazon Linux 2023)

## Prerequisites

- Docker or Finch installed on your system
- AWS CLI (for deployment)

## Building the Docker Image

To build the Docker image locally:

```bash
# Build the image
docker build -t simple-nodejs-app .

# Or using Finch
finch build -t simple-nodejs-app .
```

## Running the Container Locally

### Using Docker

```bash
# Run the container
docker run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app

# Check if the container is running
docker ps

# View container logs
docker logs simple-nodejs-app

# Test the application
curl http://localhost:3000
# Expected response: Hello World!

# Stop the container
docker stop simple-nodejs-app

# Remove the container
docker rm simple-nodejs-app
```

### Using Finch

```bash
# Run the container
finch run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app

# Check if the container is running
finch ps

# View container logs
finch logs simple-nodejs-app

# Test the application
curl http://localhost:3000
# Expected response: Hello World!

# Stop the container
finch stop simple-nodejs-app

# Remove the container
finch rm simple-nodejs-app
```

## Container Configuration

### Environment Variables

The application supports the following environment variable:

- `PORT`: Port number for the server (default: 3000)

Example with custom port:

```bash
docker run -d -p 8080:8080 -e PORT=8080 --name simple-nodejs-app simple-nodejs-app
```

### Security Features

- ✅ Runs as non-root user (`appuser`)
- ✅ Minimal base image (Amazon Linux 2023)
- ✅ Only necessary dependencies installed
- ✅ Proper file ownership and permissions

### Resource Requirements

- **CPU**: Minimal (0.25 vCPU recommended)
- **Memory**: 128MB minimum, 256MB recommended
- **Storage**: ~200MB for the image

## Troubleshooting

### Common Issues

1. **Port already in use**
   ```bash
   # Check what's using port 3000
   lsof -i :3000
   
   # Use a different port
   docker run -d -p 8080:3000 --name simple-nodejs-app simple-nodejs-app
   ```

2. **Container not starting**
   ```bash
   # Check container logs
   docker logs simple-nodejs-app
   
   # Run in interactive mode for debugging
   docker run -it --rm simple-nodejs-app /bin/bash
   ```

3. **Cannot connect to application**
   - Ensure the port mapping is correct (`-p host_port:container_port`)
   - Check if the container is running: `docker ps`
   - Verify the application is listening: `docker logs simple-nodejs-app`

### Health Check

To verify the application is responding:

```bash
# Test the endpoint
curl -f http://localhost:3000/ || echo "Application not responding"

# Expected response
Hello World!
```

## File Structure

```
.
├── Dockerfile          # Container definition
├── .dockerignore      # Files to exclude from build context
├── index.js           # Main application file
├── DOCKER.md          # This file
└── readme.md          # Application documentation
```

## Next Steps

After successfully running the container locally, you can:

1. **Push to ECR**: Push the image to Amazon Elastic Container Registry
2. **Deploy to ECS**: Use the generated CloudFormation template to deploy to Amazon ECS
3. **Set up CI/CD**: Integrate with AWS CodePipeline for automated deployments

For deployment instructions, see the CloudFormation template and deployment commands provided separately.
## AWS ECS Deployment

### CloudFormation Deployment

The application includes a CloudFormation template for deploying to Amazon ECS. The template creates:

- ECS Cluster
- ECS Service and Task Definition
- Application Load Balancer (ALB)
- Security Groups
- IAM Roles and Policies
- CloudWatch Log Group

#### Deploy with CloudFormation

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test \
  ImageTag=aws_transform_a71f3 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

#### Parameter Selection Guide

**Required Parameters:**

1. **ImageUri**: Your ECR repository URI
   - Find in AWS Console: ECR → Repositories → Select your repository
   - Format: `{account-id}.dkr.ecr.{region}.amazonaws.com/{repository-name}`

2. **ImageTag**: Docker image tag
   - Use: `aws_transform_a71f3` (or your custom tag)

3. **VpcId**: Your VPC ID
   - Find in AWS Console: VPC → Your VPCs
   - Format: `vpc-xxxxxxxxx`

4. **SubnetIds**: Comma-separated subnet IDs (minimum 2 for ALB)
   - Find in AWS Console: VPC → Subnets
   - Format: `subnet-123,subnet-456`
   - **Important**: Use public subnets for ALB accessibility

**Optional Parameters (with recommended values):**

- **TaskCpu**: `256` (0.25 vCPU) - Optimal for this lightweight application
- **TaskMemory**: `512` (512 MB) - Sufficient memory for Node.js app
- **DesiredCount**: `2` (number of running tasks for high availability)

#### Get Parameter Values

```bash
# Get your VPC ID
aws ec2 describe-vpcs --query 'Vpcs[0].VpcId' --output text

# Get subnet IDs (public subnets recommended)
aws ec2 describe-subnets \
  --filters "Name=vpc-id,Values=YOUR_VPC_ID" \
  --query 'Subnets[?MapPublicIpOnLaunch==`true`].SubnetId' \
  --output text

# Get your ECR repository URI
aws ecr describe-repositories \
  --repository-names test \
  --query 'repositories[0].repositoryUri' \
  --output text
```

### Terraform Deployment

Alternatively, you can use the generated Terraform configuration:

```bash
# Navigate to terraform directory
cd terraform

# Initialize Terraform
terraform init

# Plan the deployment
terraform plan \
  -var="image_uri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test" \
  -var="image_tag=aws_transform_a71f3" \
  -var="vpc_id=vpc-12345678" \
  -var="subnet_ids=[\"subnet-123\",\"subnet-456\"]"

# Apply the configuration
terraform apply \
  -var="image_uri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test" \
  -var="image_tag=aws_transform_a71f3" \
  -var="vpc_id=vpc-12345678" \
  -var="subnet_ids=[\"subnet-123\",\"subnet-456\"]"
```

### Post-Deployment

After successful deployment:

1. **Get ALB DNS Name**:
   ```bash
   aws cloudformation describe-stacks \
     --stack-name simple-nodejs-app-ecs \
     --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
     --output text
   ```

2. **Test the deployed application**:
   ```bash
   curl http://YOUR_ALB_DNS_NAME/
   # Expected response: Hello World!
   ```

3. **Monitor the application**:
   - CloudWatch Logs: `/ecs/simple-nodejs-app`
   - ECS Console: Monitor service health and task status
   - ALB Target Groups: Check target health

### Cleanup

To remove all AWS resources:

```bash
# CloudFormation
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs

# Terraform
cd terraform && terraform destroy
```