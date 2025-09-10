# Docker Instructions for Simple Node.js Application

This document provides instructions for building, running, and deploying the containerized Node.js application.

## Building the Docker Image

To build the Docker image locally:

```bash
docker build -t simple-node-app .
```

## Running the Container Locally

To run the container locally:

```bash
docker run -p 3000:3000 simple-node-app
```

The application will be accessible at http://localhost:3000

You should see "Hello World!" when you access this URL in your browser or use curl:

```bash
curl http://localhost:3000
```

## Running the Container in Detached Mode

To run the container in the background (detached mode):

```bash
docker run -d -p 3000:3000 simple-node-app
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

## Container Ports

The container exposes port 3000, which is the default port for the Node.js application.

## Docker Image Structure

- Base Image: Amazon Linux 2
- Node.js Version: 16.x
- Application Files:
  - index.js: Main application file
  - package.json: Node.js package configuration

## Troubleshooting

If you encounter any issues:

1. **Container fails to start**: Check the logs using `docker logs <container-id>`
2. **Cannot access the application**: Ensure port 3000 is not being used by another application
3. **Permission issues**: Ensure you have the necessary permissions to run Docker commands

## Security Considerations

- The application runs as the default user in the container
- No sensitive data is stored in the container
- No authentication is implemented in this simple application

## Customizing the Container

If you need to customize the container, you can:

1. Modify the Dockerfile and rebuild the image
2. Use environment variables (if implemented in the application)
3. Mount volumes for persistent data (not required for this simple application)

## Health Check

For production deployments, consider adding a health check to your Docker configuration:

```bash
docker run -d -p 3000:3000 --health-cmd="curl -f http://localhost:3000 || exit 1" --health-interval=30s --health-timeout=3s --health-retries=3 simple-node-app
```
## Deploying to AWS ECS using CloudFormation

A CloudFormation template has been created to deploy this application to Amazon ECS. The template is located at `cloudformation-templates/simple-node-app-ecs-infrastructure.json`.

### Prerequisites

1. AWS CLI installed and configured with appropriate permissions
2. Docker image pushed to Amazon ECR

### Deployment Steps

1. Push your Docker image to Amazon ECR:
   ```bash
   # Login to ECR
   aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-west-2.amazonaws.com
   
   # Tag the image
   docker tag simple-node-app:latest 123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-node-app:latest
   
   # Push the image
   docker push 123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-node-app:latest
   ```

2. Deploy the CloudFormation stack:
   ```bash
   # Deploy with parameter overrides
   aws cloudformation deploy \
   --template-file cloudformation-templates/simple-node-app-ecs-infrastructure.json \
   --stack-name simple-node-app-ecs \
   --capabilities CAPABILITY_IAM \
   --parameter-overrides \
   ImageUri=123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-node-app \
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
  - Find your VPC ID using: `aws ec2 describe-vpcs --query "Vpcs[].VpcId"`
- **SubnetIds**: Comma-separated list of subnet IDs where the application will be deployed
  - Find your subnet IDs using: `aws ec2 describe-subnets --query "Subnets[].SubnetId"`
- **TaskCpu**: CPU units for the ECS task (recommended: 512 for this simple application)
- **TaskMemory**: Memory (in MiB) for the ECS task (recommended: 1024 for this simple application)

### Monitoring the Deployment

1. Monitor the CloudFormation stack creation:
   ```bash
   aws cloudformation describe-stacks --stack-name simple-node-app-ecs
   ```

2. Once deployed, find the application URL:
   ```bash
   aws cloudformation describe-stacks \
   --stack-name simple-node-app-ecs \
   --query "Stacks[0].Outputs[?OutputKey=='ServiceURL'].OutputValue" \
   --output text
   ```

### Cleaning Up

To delete the CloudFormation stack and all associated resources:
```bash
aws cloudformation delete-stack --stack-name simple-node-app-ecs
```