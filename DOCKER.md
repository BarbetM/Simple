# Docker Instructions for Simple Node.js Application

This document provides instructions for building and running the containerized Simple Node.js HTTP Server application.

## Prerequisites

- Docker or Finch installed on your system
- Access to the application source code

## Building the Docker Image

To build the Docker image, run the following command from the root directory of the project:

```bash
docker build -t simple-nodejs-app:latest .
```

Or if using Finch:

```bash
finch build -t simple-nodejs-app:latest .
```

### Build Details

The Dockerfile:
- Uses Amazon Linux 2023 as the base image
- Installs Node.js 18.20.8
- Creates a non-root user (appuser) for security
- Copies the application files
- Exposes port 3000
- Configures the server to listen on 0.0.0.0 (accessible from outside the container)

## Running the Container

### Using Docker

To run the container with Docker:

```bash
docker run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app:latest
```

### Using Finch

To run the container with Finch:

```bash
finch run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app:latest
```

### Command Explanation

- `-d`: Run container in detached mode (background)
- `-p 3000:3000`: Map port 3000 from the container to port 3000 on the host
- `--name simple-nodejs-app`: Assign a name to the container
- `simple-nodejs-app:latest`: The image name and tag to use

## Testing the Application

Once the container is running, you can test the application:

### Using curl

```bash
curl http://localhost:3000
```

Expected response:
```
Hello World!
```

### Using a Web Browser

Open your browser and navigate to:
```
http://localhost:3000
```

You should see "Hello World!" displayed.

## Container Management

### View Running Containers

Docker:
```bash
docker ps
```

Finch:
```bash
finch ps
```

### View Container Logs

Docker:
```bash
docker logs simple-nodejs-app
```

Finch:
```bash
finch logs simple-nodejs-app
```

Expected log output:
```
Server running at http://0.0.0.0:3000/
```

### Stop the Container

Docker:
```bash
docker stop simple-nodejs-app
```

Finch:
```bash
finch stop simple-nodejs-app
```

### Start the Container Again

Docker:
```bash
docker start simple-nodejs-app
```

Finch:
```bash
finch start simple-nodejs-app
```

### Remove the Container

Docker:
```bash
docker rm simple-nodejs-app
```

Finch:
```bash
finch rm simple-nodejs-app
```

### Remove the Image

Docker:
```bash
docker rmi simple-nodejs-app:latest
```

Finch:
```bash
finch rmi simple-nodejs-app:latest
```

## Troubleshooting

### Port Already in Use

If you get an error that port 3000 is already in use:

1. Check what's using the port:
   ```bash
   lsof -i :3000
   ```

2. Either stop the process using that port, or map to a different host port:
   ```bash
   docker run -d -p 8080:3000 --name simple-nodejs-app simple-nodejs-app:latest
   ```
   Then access the application at `http://localhost:8080`

### Container Exits Immediately

Check the container logs to see what went wrong:
```bash
docker logs simple-nodejs-app
```

### Cannot Connect to Application

1. Verify the container is running:
   ```bash
   docker ps
   ```

2. Check the container logs:
   ```bash
   docker logs simple-nodejs-app
   ```

3. Verify port mapping:
   ```bash
   docker port simple-nodejs-app
   ```

## Security Features

The containerized application includes several security best practices:

- ✅ Runs as a non-root user (appuser)
- ✅ Uses a specific base image version (Amazon Linux 2023)
- ✅ Minimal attack surface (only necessary packages installed)
- ✅ Clean package cache to reduce image size
- ✅ Proper file ownership and permissions

## Application Details

- **Base Image**: public.ecr.aws/amazonlinux/amazonlinux:2023
- **Node.js Version**: 18.20.8
- **Application Port**: 3000
- **User**: appuser (non-root)
- **Working Directory**: /app

## Deploying to AWS ECS

### Prerequisites for AWS Deployment

- AWS CLI installed and configured
- AWS account with appropriate permissions
- Docker image pushed to Amazon ECR (Elastic Container Registry)
- VPC with at least 2 subnets

### Step 1: Push Docker Image to ECR

First, create an ECR repository (if not already created):

```bash
aws ecr create-repository --repository-name simple-nodejs-app --region us-east-1
```

Authenticate Docker to your ECR registry:

```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <YOUR_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com
```

Tag your image:

```bash
docker tag simple-nodejs-app:latest <YOUR_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-app:latest
```

Push the image:

```bash
docker push <YOUR_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-app:latest
```

### Step 2: Deploy with CloudFormation

The CloudFormation template is located at: `cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`

Deploy the stack using the AWS CLI:

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
    ImageUri=<YOUR_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-app \
    ImageTag=latest \
    VpcId=vpc-xxxxxxxx \
    SubnetIds=subnet-xxxxxxxx,subnet-yyyyyyyy \
    TaskCpu=256 \
    TaskMemory=512
```

#### Parameter Selection Guide

**Required Parameters:**

- **ImageUri**: Your ECR repository URI (without the tag)
  - Format: `<YOUR_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/simple-nodejs-app`
  - Find it: `aws ecr describe-repositories --repository-name simple-nodejs-app --query 'repositories[0].repositoryUri' --output text`

- **ImageTag**: The tag of your Docker image (e.g., `latest`, `v1.0.0`)

- **VpcId**: The ID of your VPC where the ECS service will run
  - Find it: `aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==\`Name\`].Value|[0]]' --output table`

- **SubnetIds**: Comma-separated list of at least 2 subnet IDs in different availability zones
  - Find them: `aws ec2 describe-subnets --filters "Name=vpc-id,Values=<YOUR_VPC_ID>" --query 'Subnets[*].[SubnetId,AvailabilityZone]' --output table`

**Optional Parameters (with recommended values for this application):**

- **TaskCpu**: CPU units for the task (256 = 0.25 vCPU)
  - **Recommended**: `256` (sufficient for this lightweight Node.js app)
  - Options: 256, 512, 1024, 2048, 4096

- **TaskMemory**: Memory in MB for the task
  - **Recommended**: `512` MB (adequate for this simple application)
  - Options: 512, 1024, 2048, 4096, 8192

### Step 3: Deploy with Terraform (Alternative)

The Terraform configuration is located in the `terraform/` directory.

Initialize Terraform:

```bash
cd terraform
terraform init
```

Create a `terraform.tfvars` file with your values:

```hcl
app_name    = "simple-nodejs-app"
environment = "production"
image_uri   = "<YOUR_ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-app"
image_tag   = "latest"
vpc_id      = "vpc-xxxxxxxx"
subnet_ids  = ["subnet-xxxxxxxx", "subnet-yyyyyyyy"]
task_cpu    = "256"
task_memory = "512"
```

Plan and apply:

```bash
terraform plan
terraform apply
```

### Step 4: Access Your Application

After deployment, get the Application Load Balancer DNS name:

**Using CloudFormation:**
```bash
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-app-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text
```

**Using Terraform:**
```bash
terraform output load_balancer_dns
```

Access your application:
```bash
curl http://<LOAD_BALANCER_DNS>
```

Or open in your browser: `http://<LOAD_BALANCER_DNS>`

### Monitoring and Logs

View ECS service logs in CloudWatch:

```bash
aws logs tail /ecs/simple-nodejs-app --follow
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

## Architecture Overview

The deployment creates:
- ECS Cluster
- ECS Service with Fargate launch type
- Application Load Balancer
- Target Group
- Security Groups
- IAM Roles and Policies
- CloudWatch Log Group

The application runs on AWS Fargate (serverless containers) with automatic scaling capabilities.
