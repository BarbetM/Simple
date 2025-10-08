# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Application Overview

- **Application Type**: Simple Node.js HTTP Server
- **Port**: 3000
- **Response**: "Hello World!" to all HTTP requests
- **Base Image**: Amazon Linux 2023
- **Runtime**: Node.js (latest available in Amazon Linux 2023)

## Prerequisites

- Docker or compatible container runtime (e.g., Finch, Podman)
- AWS CLI (for deployment)

## Building the Docker Image

```bash
# Build the Docker image
docker build -t simple-node-app .

# Or using Finch
finch build -t simple-node-app .
```

## Running the Container Locally

### Basic Run Command
```bash
# Run the container with port mapping
docker run -p 3000:3000 simple-node-app

# Or using Finch
finch run -p 3000:3000 simple-node-app
```

### Run in Background (Detached Mode)
```bash
# Run in background
docker run -d -p 3000:3000 --name simple-node-server simple-node-app

# Or using Finch
finch run -d -p 3000:3000 --name simple-node-server simple-node-app
```

### Testing the Application
Once the container is running, you can test it:

```bash
# Using curl
curl http://localhost:3000

# Expected response: Hello World!
```

Or open your web browser and navigate to: `http://localhost:3000`

## Container Management

### View Running Containers
```bash
docker ps
# or
finch ps
```

### View Container Logs
```bash
docker logs simple-node-server
# or
finch logs simple-node-server
```

### Stop the Container
```bash
docker stop simple-node-server
# or
finch stop simple-node-server
```

### Remove the Container
```bash
docker rm simple-node-server
# or
finch rm simple-node-server
```

## Health Check

The container includes a built-in health check that:
- Runs every 30 seconds
- Has a 3-second timeout
- Allows 5 seconds for startup
- Retries up to 3 times
- Tests the HTTP endpoint using Node.js built-in modules

Check container health status:
```bash
docker inspect simple-node-server | grep -A 10 "Health"
# or
finch inspect simple-node-server | grep -A 10 "Health"
```

## Security Features

- ✅ **Non-root user**: Application runs as `appuser` (not root)
- ✅ **Minimal base image**: Uses Amazon Linux 2023
- ✅ **Clean package management**: Removes package cache after installation
- ✅ **Proper file ownership**: Files are owned by the application user
- ✅ **Health monitoring**: Built-in health check for container orchestration

## Troubleshooting

### Container Won't Start
1. Check if port 3000 is already in use:
   ```bash
   netstat -tulpn | grep :3000
   # or
   lsof -i :3000
   ```

2. Check container logs:
   ```bash
   docker logs simple-node-server
   ```

### Application Not Responding
1. Verify the container is running:
   ```bash
   docker ps
   ```

2. Check health status:
   ```bash
   docker inspect simple-node-server --format='{{.State.Health.Status}}'
   ```

3. Test from inside the container:
   ```bash
   docker exec -it simple-node-server node -e "
   const http = require('http');
   const req = http.request({hostname: 'localhost', port: 3000}, (res) => {
     console.log('Status:', res.statusCode);
     res.on('data', (chunk) => console.log('Response:', chunk.toString()));
   });
   req.end();
   "
   ```

## Environment Variables

This application doesn't use environment variables, but you can pass them if needed:

```bash
docker run -p 3000:3000 -e NODE_ENV=production simple-node-app
```

## Resource Requirements

**Minimum Requirements:**
- CPU: 0.1 vCPU
- Memory: 64 MB
- Disk: 100 MB

**Recommended for Production:**
- CPU: 0.25 vCPU
- Memory: 128 MB
- Disk: 200 MB

## Next Steps

After testing locally, you can:
1. Push the image to Amazon ECR
2. Deploy to Amazon ECS using the provided CloudFormation template
3. Set up monitoring and logging
4. Configure auto-scaling based on your needs

For deployment instructions, see the CloudFormation template section below.
## AWS ECS Deployment

### CloudFormation Deployment

The application includes a CloudFormation template for deploying to Amazon ECS. The template is located at:
`cloudformation-templates/simple-node-app-ecs-infrastructure.json`

#### Deploy with AWS CLI

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-node-app-ecs-infrastructure.json \
  --stack-name simple-node-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_4802e \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=512 \
  TaskMemory=1024
```

#### Parameter Selection Guide

**Required Parameters:**
- `ImageUri`: Your ECR repository URI (format: `account-id.dkr.ecr.region.amazonaws.com/repository-name`)
- `ImageTag`: Docker image tag (e.g., `latest`, `v1.0.0`, or `aws_transform_4802e`)
- `VpcId`: Your VPC ID where ECS tasks will run
- `SubnetIds`: Comma-separated list of subnet IDs (use private subnets for security)

**Optional Parameters (with recommended values):**
- `TaskCpu`: **512** (0.5 vCPU) - Optimal for this lightweight application
- `TaskMemory`: **1024** (1 GB) - Sufficient memory with headroom for Node.js
- `DesiredCount`: **2** (for high availability)
- `ContainerPort`: **3000** (matches application port)

**How to find your parameters:**

1. **VPC ID**: 
   ```bash
   aws ec2 describe-vpcs --query 'Vpcs[?IsDefault==`true`].VpcId' --output text
   ```

2. **Subnet IDs**:
   ```bash
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID" \
     --query 'Subnets[?MapPublicIpOnLaunch==`false`].SubnetId' --output text
   ```

3. **ECR Repository URI**:
   ```bash
   aws ecr describe-repositories --repository-names matt-simple \
     --query 'repositories[0].repositoryUri' --output text
   ```

#### Deployment Steps

1. **Push Docker image to ECR** (see ECR section below)
2. **Deploy the CloudFormation stack**:
   ```bash
   aws cloudformation deploy \
     --template-file cloudformation-templates/simple-node-app-ecs-infrastructure.json \
     --stack-name simple-node-app-ecs \
     --capabilities CAPABILITY_IAM \
     --parameter-overrides \
     ImageUri=YOUR_ECR_URI \
     ImageTag=latest \
     VpcId=YOUR_VPC_ID \
     SubnetIds=subnet-xxx,subnet-yyy \
     TaskCpu=512 \
     TaskMemory=1024
   ```

3. **Monitor deployment**:
   ```bash
   aws cloudformation describe-stacks --stack-name simple-node-app-ecs \
     --query 'Stacks[0].StackStatus'
   ```

4. **Get Application Load Balancer URL**:
   ```bash
   aws cloudformation describe-stacks --stack-name simple-node-app-ecs \
     --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerURL`].OutputValue' --output text
   ```

### Terraform Deployment

Terraform configuration files are available in the `terraform/` directory:

```bash
# Initialize Terraform
cd terraform
terraform init

# Plan the deployment
terraform plan -var="image_uri=YOUR_ECR_URI" -var="image_tag=latest"

# Apply the configuration
terraform apply -var="image_uri=YOUR_ECR_URI" -var="image_tag=latest"
```

### What Gets Deployed

The deployment templates create:

- **ECS Cluster**: Container orchestration platform
- **ECS Service**: Manages desired number of tasks
- **ECS Task Definition**: Container configuration
- **Application Load Balancer**: Distributes traffic across containers
- **Security Groups**: Network access controls
- **IAM Roles**: Permissions for ECS tasks and services
- **CloudWatch Log Group**: Centralized logging
- **Auto Scaling**: Automatic scaling based on CPU/memory usage

### Post-Deployment

After successful deployment:

1. **Access your application** via the Load Balancer URL
2. **Monitor logs** in CloudWatch
3. **Set up alarms** for monitoring
4. **Configure auto-scaling** policies as needed

### Cleanup

To remove all resources:

**CloudFormation:**
```bash
aws cloudformation delete-stack --stack-name simple-node-app-ecs
```

**Terraform:**
```bash
cd terraform
terraform destroy
```