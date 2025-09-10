# Docker Instructions for Simple Node.js Application

This document provides instructions for building, running, and deploying the containerized Node.js application.

## Building the Docker Image

To build the Docker image, run the following command from the root directory of the project:

```bash
docker build -t simple-nodejs-app .
```

## Running the Docker Container Locally

To run the Docker container locally, use the following command:

```bash
docker run -p 3000:3000 -d simple-nodejs-app
```

This will:
- Start the container in detached mode (`-d`)
- Map port 3000 from the container to port 3000 on your host machine (`-p 3000:3000`)

## Accessing the Application

Once the container is running, you can access the application by:

- Opening your web browser and navigating to: `http://localhost:3000`
- Using curl: `curl http://localhost:3000`

The application will respond with:
```
Hello World!
```

## Stopping the Container

To stop the running container:

1. Find the container ID:
```bash
docker ps
```

2. Stop the container:
```bash
docker stop <container-id>
```

## Environment Variables

The application supports the following environment variables:

- `HOST`: The host address to bind to (default: `0.0.0.0`)
- `PORT`: The port to listen on (default: `3000`)

Example of running with custom environment variables:

```bash
docker run -p 8080:8080 -e PORT=8080 -d simple-nodejs-app
```

## Docker Image Details

- Base Image: `public.ecr.aws/amazonlinux/amazonlinux:2`
- Exposed Port: 3000
- Node.js Version: 16.x
## Deploying to AWS ECS using CloudFormation

A CloudFormation template has been provided to deploy this application to Amazon ECS. The template creates all necessary resources including:

- ECS Cluster
- ECS Task Definition
- ECS Service
- Application Load Balancer
- Security Groups
- IAM Roles
- CloudWatch Log Group

### Prerequisites

Before deploying, you need:

1. An AWS account with appropriate permissions
2. AWS CLI installed and configured
3. Docker image pushed to Amazon ECR

### Pushing the Docker Image to ECR

1. Authenticate to your ECR registry:
   ```bash
   aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-west-2.amazonaws.com
   ```

2. Tag your image:
   ```bash
   docker tag simple-nodejs-app:latest YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app:latest
   ```

3. Push the image:
   ```bash
   docker push YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app:latest
   ```

### Deploying with CloudFormation

Deploy the CloudFormation template with parameter overrides:

```bash
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=YOUR_AWS_ACCOUNT_ID.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app \
  ImageTag=latest \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

### Parameter Selection Guide

- **ImageUri**: The URI of your ECR repository (without the tag)
- **ImageTag**: The tag of your Docker image (e.g., latest)
- **VpcId**: The ID of the VPC where you want to deploy the application
  - Find this in the AWS Console under VPC > Your VPCs
- **SubnetIds**: Comma-separated list of subnet IDs where the application will be deployed
  - Choose at least two subnets in different Availability Zones for high availability
  - Find these in the AWS Console under VPC > Subnets
- **TaskCpu**: The amount of CPU to allocate to the container (in CPU units)
  - 256 (.25 vCPU) is sufficient for this simple application
- **TaskMemory**: The amount of memory to allocate to the container (in MiB)
  - 512 MiB is sufficient for this simple application

### Accessing the Deployed Application

After the CloudFormation stack is created successfully, you can find the URL of your application in the Outputs section of the CloudFormation stack in the AWS Console or by running:

```bash
aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs --query "Stacks[0].Outputs[?OutputKey=='ServiceURL'].OutputValue" --output text
```

### Cleaning Up

To delete all resources created by the CloudFormation stack:

```bash
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs
```