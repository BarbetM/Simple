# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building, running, and deploying the containerized version of the Simple Node.js HTTP Server.

## Prerequisites

- Docker installed on your system
- AWS CLI (for deployment to AWS)

## Building the Docker Image

To build the Docker image, run the following command from the root directory of the project:

```bash
docker build -t simple-nodejs-server .
```

## Running the Docker Container Locally

To run the container locally, exposing port 3000:

```bash
docker run -p 3000:3000 simple-nodejs-server
```

The application will be accessible at http://localhost:3000

## Testing the Application

You can test the application using curl:

```bash
curl http://localhost:3000
```

Expected output:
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

## Container Details

- Base Image: Amazon Linux 2023
- Exposed Port: 3000
- Application: Simple Node.js HTTP server
- Dependencies: None (uses built-in Node.js modules)

## Environment Variables

This application doesn't use any environment variables.

## Notes

- The application has been modified to listen on all interfaces (0.0.0.0) instead of just localhost (127.0.0.1) to make it accessible from outside the container.
- No persistent storage is needed for this application.
## Deploying to AWS ECS using CloudFormation

The repository includes a CloudFormation template that can be used to deploy the containerized application to Amazon ECS.

### Prerequisites for Deployment

- AWS CLI configured with appropriate permissions
- An Amazon ECR repository containing your Docker image
- A VPC with at least two subnets in different Availability Zones

### Deployment Steps

1. Push your Docker image to Amazon ECR:

```bash
# Login to ECR
aws ecr get-login-password --region <your-region> | docker login --username AWS --password-stdin <your-account-id>.dkr.ecr.<your-region>.amazonaws.com

# Tag your image
docker tag simple-nodejs-server:latest <your-account-id>.dkr.ecr.<your-region>.amazonaws.com/<your-repository>:latest

# Push the image
docker push <your-account-id>.dkr.ecr.<your-region>.amazonaws.com/<your-repository>:latest
```

2. Deploy the CloudFormation template:

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
--template-file cloudformation-templates/simple-nodejs-server-ecs-infrastructure.json \
--stack-name simple-nodejs-server-ecs \
--capabilities CAPABILITY_IAM \
--parameter-overrides \
ImageUri=<your-account-id>.dkr.ecr.<your-region>.amazonaws.com/<your-repository> \
ImageTag=latest \
VpcId=vpc-12345678 \
SubnetIds=subnet-123,subnet-456 \
TaskCpu=512 \
TaskMemory=1024
```

### Parameter Selection Guide

- **ImageUri**: The URI of your ECR repository (without the tag)
- **ImageTag**: The tag of your Docker image (e.g., latest)
- **VpcId**: The ID of the VPC where you want to deploy the application
  - Find this in the AWS Console under VPC > Your VPCs
- **SubnetIds**: A comma-separated list of at least two subnet IDs in different Availability Zones
  - Find these in the AWS Console under VPC > Subnets
- **TaskCpu**: The amount of CPU to allocate to the ECS task (in CPU units)
  - Recommended: 512 for this simple application
- **TaskMemory**: The amount of memory to allocate to the ECS task (in MiB)
  - Recommended: 1024 for this simple application

### Accessing the Deployed Application

After the CloudFormation stack is created successfully, you can access your application using the Load Balancer DNS name:

1. Go to the AWS Console > CloudFormation > Stacks > simple-nodejs-server-ecs > Outputs
2. Find the "LoadBalancerDNS" output value
3. Open this URL in your browser or use curl to access the application

### Cleaning Up

To delete all resources created by the CloudFormation stack:

```bash
aws cloudformation delete-stack --stack-name simple-nodejs-server-ecs
```