# Docker Instructions for Simple Node.js Application

This document provides instructions for building and running the containerized Simple Node.js HTTP server application.

## Prerequisites

- Docker installed on your system
- Basic familiarity with Docker commands

## Application Overview

This is a simple Node.js HTTP server that:
- Listens on port 3000 (configurable via PORT environment variable)
- Responds with "Hello World!" to all HTTP requests
- Uses only Node.js built-in modules (no external dependencies)
- Runs as a non-root user for security

## Building the Docker Image

To build the Docker image locally:

```bash
# Navigate to the project directory
cd /path/to/your/project

# Build the Docker image
docker build -t simple-node-app .
```

## Running the Container

### Basic Run Command

```bash
# Run the container with port mapping
docker run -p 3000:3000 simple-node-app
```

### Run with Custom Port

```bash
# Run with a different port using environment variable
docker run -p 8080:8080 -e PORT=8080 simple-node-app
```

### Run in Detached Mode

```bash
# Run in background (detached mode)
docker run -d -p 3000:3000 --name simple-node-container simple-node-app
```

## Testing the Application

Once the container is running, you can test it using:

### Using curl
```bash
curl http://localhost:3000
```

### Using a web browser
Navigate to: `http://localhost:3000`

Expected response: `Hello World!`

## Container Management

### View Running Containers
```bash
docker ps
```

### View Container Logs
```bash
docker logs simple-node-container
```

### Stop the Container
```bash
docker stop simple-node-container
```

### Remove the Container
```bash
docker rm simple-node-container
```

### Remove the Image
```bash
docker rmi simple-node-app
```

## Docker Image Details

- **Base Image**: `public.ecr.aws/amazonlinux/amazonlinux:2023`
- **Node.js Version**: Latest available in Amazon Linux 2023 repository
- **Working Directory**: `/app`
- **Exposed Port**: 3000
- **User**: `appuser` (non-root for security)
- **Entry Point**: `node index.js`

## Environment Variables

- `PORT`: Port number for the server to listen on (default: 3000)

## Security Features

- Runs as non-root user (`appuser`)
- Minimal base image with only necessary packages
- No unnecessary files included (via .dockerignore)

## Troubleshooting

### Container Won't Start
- Check if port 3000 is already in use: `netstat -tulpn | grep 3000`
- Try using a different port: `docker run -p 8080:3000 simple-node-app`

### Can't Access Application
- Ensure port mapping is correct: `-p host_port:container_port`
- Check if container is running: `docker ps`
- Verify container logs: `docker logs <container_name>`

### Build Failures
- Ensure Docker daemon is running
- Check Dockerfile syntax
- Verify all required files are present

## File Structure

```
project/
├── Dockerfile          # Container definition
├── .dockerignore       # Files to exclude from build context
├── index.js           # Main application file
├── readme.md          # Application documentation
└── DOCKER.md          # This file
```
## AWS ECS Deployment

### CloudFormation Template

A CloudFormation template has been generated to deploy this application to Amazon ECS. The template is located at:
`cloudformation-templates/simple-node-app-ecs-infrastructure.json`

### Deployment Command

Deploy the application to AWS ECS using the following AWS CLI command:

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-node-app-ecs-infrastructure.json \
  --stack-name simple-node-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_71618 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

### Parameter Selection Guide

Before deploying, you need to gather the following AWS resource information:

#### Required Parameters:

1. **ImageUri**: Your ECR repository URI
   - Find this in AWS Console: ECR > Repositories > Select your repository
   - Format: `<account-id>.dkr.ecr.<region>.amazonaws.com/<repository-name>`

2. **ImageTag**: The tag of your Docker image in ECR
   - Use a specific tag like `latest`, `v1.0.0`, or `aws_transform_71618`

3. **VpcId**: Your VPC ID where the ECS service will run
   - Find this in AWS Console: VPC > Your VPCs
   - Format: `vpc-xxxxxxxxx`

4. **SubnetIds**: Comma-separated list of subnet IDs (minimum 2 for high availability)
   - Find this in AWS Console: VPC > Subnets
   - Format: `subnet-123,subnet-456`
   - Recommend using private subnets with NAT Gateway for security

#### Optional Parameters (with recommended values):

5. **TaskCpu**: CPU units for the ECS task (default: 256)
   - Recommended: `256` (0.25 vCPU) - sufficient for this simple application
   - Options: 256, 512, 1024, 2048, 4096

6. **TaskMemory**: Memory in MB for the ECS task (default: 512)
   - Recommended: `512` MB - adequate for this lightweight Node.js app
   - Must be compatible with CPU selection (see AWS ECS documentation)

### Pre-deployment Steps

1. **Push Docker Image to ECR**:
   ```bash
   # Tag your local image
   docker tag simple-node-app <account-id>.dkr.ecr.<region>.amazonaws.com/matt-simple:aws_transform_71618
   
   # Login to ECR
   aws ecr get-login-password --region <region> | docker login --username AWS --password-stdin <account-id>.dkr.ecr.<region>.amazonaws.com
   
   # Push the image
   docker push <account-id>.dkr.ecr.<region>.amazonaws.com/matt-simple:aws_transform_71618
   ```

2. **Verify Prerequisites**:
   - AWS CLI configured with appropriate permissions
   - VPC with public/private subnets
   - Internet Gateway (for public subnets) or NAT Gateway (for private subnets)
   - ECR repository created and image pushed

### Post-deployment

After successful deployment, the CloudFormation stack will create:
- ECS Cluster
- ECS Service
- ECS Task Definition
- Application Load Balancer
- Security Groups
- IAM Roles and Policies

The application will be accessible via the Application Load Balancer DNS name, which you can find in the CloudFormation stack outputs.

### Monitoring and Logs

- **ECS Console**: Monitor service health and task status
- **CloudWatch Logs**: Application logs are automatically sent to CloudWatch
- **Load Balancer**: Monitor traffic and health checks in EC2 Console

### Cleanup

To remove all resources:
```bash
aws cloudformation delete-stack --stack-name simple-node-app-ecs
```