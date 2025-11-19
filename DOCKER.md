# Docker Instructions for Simple Node.js HTTP Server

## Overview
This document provides instructions for building, running, and deploying the containerized Node.js HTTP server application.

## Application Details
- **Application Type:** Node.js HTTP Server
- **Port:** 3000
- **Base Image:** Amazon Linux 2023
- **Node.js Version:** 18.x
- **Response:** Returns "Hello World!" to all HTTP requests

## Prerequisites
- Docker or Finch installed on your system
- AWS CLI configured (for ECR deployment)

## Building the Docker Image

### Using Docker
```bash
docker build -t simple-nodejs-app .
```

### Using Finch
```bash
finch build -t simple-nodejs-app .
```

## Running the Container Locally

### Using Docker
```bash
# Run the container
docker run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app

# View logs
docker logs simple-nodejs-app

# Stop the container
docker stop simple-nodejs-app

# Remove the container
docker rm simple-nodejs-app
```

### Using Finch
```bash
# Run the container
finch run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app

# View logs
finch logs simple-nodejs-app

# Stop the container
finch stop simple-nodejs-app

# Remove the container
finch rm simple-nodejs-app
```

## Testing the Application

Once the container is running, you can test it using:

### Using curl
```bash
curl http://localhost:3000
```

### Using a web browser
Open your browser and navigate to:
```
http://localhost:3000
```

Expected response:
```
Hello World!
```

## Container Details

### Security Features
- ✅ Runs as non-root user (`appuser`)
- ✅ Minimal base image (Amazon Linux 2023)
- ✅ Only necessary dependencies installed
- ✅ Clean package manager cache to reduce image size

### Network Configuration
- The application listens on `0.0.0.0:3000` inside the container
- Port 3000 is exposed and can be mapped to any host port
- Modified from original `127.0.0.1` to allow external container access

### Image Optimization
- Uses `.dockerignore` to exclude unnecessary files
- Cleans DNF cache after package installation
- Minimal layer count for faster builds

## Troubleshooting

### Port Already in Use
If you see an error about port 3000 being in use:
```bash
# Use a different host port
docker run -d -p 8080:3000 --name simple-nodejs-app simple-nodejs-app

# Then access via http://localhost:8080
```

### Container Won't Start
Check the logs:
```bash
docker logs simple-nodejs-app
```

### Permission Issues
The container runs as a non-root user (`appuser`). If you encounter permission issues, verify that all files are properly owned by `appuser:appuser`.

## Deployment to AWS ECS

### Prerequisites for ECS Deployment
- AWS CLI installed and configured
- Docker image pushed to Amazon ECR
- VPC with at least 2 subnets (public or private with NAT gateway)
- Appropriate IAM permissions to create CloudFormation stacks

### Step 1: Push Docker Image to ECR

First, authenticate Docker to your ECR registry:
```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
```

Tag your image:
```bash
docker tag simple-nodejs-app:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/mstillo-test:latest
```

Push the image:
```bash
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/mstillo-test:latest
```

### Step 2: Deploy Using CloudFormation

The CloudFormation template is located at: `cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`

#### Required Parameters:
- **ImageUri**: Your ECR repository URI (e.g., `<account-id>.dkr.ecr.us-east-1.amazonaws.com/mstillo-test`)
- **ImageTag**: The image tag to deploy (e.g., `latest` or `aws_transform_137a1`)
- **VpcId**: The VPC ID where ECS will run (e.g., `vpc-12345678`)
- **SubnetIds**: Comma-separated list of subnet IDs (e.g., `subnet-123,subnet-456`)

#### Optional Parameters:
- **TaskCpu**: CPU units for the task (default: `256` - 0.25 vCPU)
- **TaskMemory**: Memory for the task in MB (default: `512` MB)
- **DesiredCount**: Number of tasks to run (default: `1`)
- **ContainerPort**: Application port (default: `3000`)

#### Recommended Values for This Application:
- **TaskCpu**: `256` (0.25 vCPU) - Sufficient for this lightweight application
- **TaskMemory**: `512` MB - Adequate for Node.js runtime and application

#### How to Find Required Parameters:

**VPC ID:**
```bash
aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==`Name`].Value|[0]]' --output table
```

**Subnet IDs:**
```bash
aws ec2 describe-subnets --filters "Name=vpc-id,Values=<your-vpc-id>" --query 'Subnets[*].[SubnetId,AvailabilityZone,CidrBlock]' --output table
```

**ECR Repository URI:**
```bash
aws ecr describe-repositories --repository-names mstillo-test --query 'repositories[0].repositoryUri' --output text
```

#### Deploy Command:
```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
    ImageUri=<account-id>.dkr.ecr.us-east-1.amazonaws.com/mstillo-test \
    ImageTag=latest \
    VpcId=vpc-12345678 \
    SubnetIds=subnet-123,subnet-456 \
    TaskCpu=256 \
    TaskMemory=512
```

#### Monitor Deployment:
```bash
# Check stack status
aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs --query 'Stacks[0].StackStatus'

# Get stack outputs (including Load Balancer URL)
aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs --query 'Stacks[0].Outputs'
```

### Step 3: Deploy Using Terraform

The Terraform configuration files are located in the `terraform/` directory.

#### Initialize Terraform:
```bash
cd terraform
terraform init
```

#### Configure Variables:
Create a `terraform.tfvars` file:
```hcl
app_name      = "simple-nodejs-app"
image_uri     = "<account-id>.dkr.ecr.us-east-1.amazonaws.com/mstillo-test"
image_tag     = "latest"
vpc_id        = "vpc-12345678"
subnet_ids    = ["subnet-123", "subnet-456"]
task_cpu      = "256"
task_memory   = "512"
desired_count = 1
container_port = 3000
```

#### Deploy:
```bash
# Preview changes
terraform plan

# Apply changes
terraform apply

# Get outputs (including Load Balancer URL)
terraform output
```

#### Destroy Infrastructure:
```bash
terraform destroy
```

### Step 4: Access Your Application

After deployment completes, get the Application Load Balancer URL:

**Using CloudFormation:**
```bash
aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerUrl`].OutputValue' \
  --output text
```

**Using Terraform:**
```bash
terraform output load_balancer_url
```

Access your application:
```bash
curl http://<load-balancer-url>
```

Expected response:
```
Hello World!
```

### Cleanup

**CloudFormation:**
```bash
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs
```

**Terraform:**
```bash
terraform destroy
```

### Architecture Overview

The deployment creates:
- **ECS Cluster**: Container orchestration
- **ECS Service**: Manages task lifecycle
- **ECS Task Definition**: Defines container configuration
- **Application Load Balancer**: Distributes traffic
- **Target Group**: Routes traffic to ECS tasks
- **Security Groups**: Controls network access
- **IAM Roles**: Provides necessary permissions
- **CloudWatch Log Group**: Stores application logs

### Monitoring and Logs

View application logs:
```bash
# List log streams
aws logs describe-log-streams --log-group-name /ecs/simple-nodejs-app

# Tail logs
aws logs tail /ecs/simple-nodejs-app --follow
```

## Additional Commands

### View running containers
```bash
docker ps
```

### View all containers (including stopped)
```bash
docker ps -a
```

### Remove the image
```bash
docker rmi simple-nodejs-app
```

### Inspect the container
```bash
docker inspect simple-nodejs-app
```

### Execute commands inside the running container
```bash
docker exec -it simple-nodejs-app /bin/bash
```

## Notes

- The original application was modified to listen on `0.0.0.0` instead of `127.0.0.1` to allow external access to the containerized application
- No package.json is required as the application uses only Node.js built-in modules
- The container uses Node.js 18.x from the Amazon Linux 2023 repository
