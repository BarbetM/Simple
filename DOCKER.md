# Docker Instructions for Simple Node.js Application

This document provides instructions for building, running, and deploying the containerized Node.js application.

## Building the Docker Image

To build the Docker image locally:

```bash
docker build -t simple-nodejs-app .
```

## Running the Container Locally

To run the container locally:

```bash
docker run -p 3000:3000 simple-nodejs-app
```

This will start the application and map port 3000 from the container to port 3000 on your host machine.

You can access the application by navigating to:
- http://localhost:3000 in your web browser, or
- Using curl: `curl http://localhost:3000`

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

- **Base Image**: Amazon Linux 2023
- **Exposed Port**: 3000
- **Application**: Simple Node.js HTTP server
- **User**: Non-root user (appuser) with UID 1001

## Security Considerations

- The container runs as a non-root user for improved security
- No unnecessary packages are installed
- The base image is regularly updated with security patches

## Environment Variables

This application doesn't use any environment variables.

## Troubleshooting

If you encounter issues:

1. **Container fails to start**: Check if port 3000 is already in use on your host machine
2. **Cannot access the application**: Verify the container is running with `docker ps`
3. **Application errors**: Check the container logs with `docker logs <container-id>`
## Deploying to AWS ECS using CloudFormation

A CloudFormation template has been generated to deploy this application to Amazon ECS. The template is located at `cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`.

### Prerequisites

- AWS CLI installed and configured with appropriate permissions
- An ECR repository where you've pushed your Docker image
- A VPC with at least two subnets in different Availability Zones

### Deployment Steps

1. Push your Docker image to Amazon ECR:
   ```bash
   # Login to ECR
   aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-west-2.amazonaws.com
   
   # Tag the image
   docker tag simple-nodejs-app:latest 123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app:latest
   
   # Push the image
   docker push 123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app:latest
   ```

2. Deploy the CloudFormation stack:
   ```bash
   # Deploy with parameter overrides
   aws cloudformation deploy \
   --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
   --stack-name simple-nodejs-app-ecs \
   --capabilities CAPABILITY_IAM \
   --parameter-overrides \
   ImageUri=123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app \
   ImageTag=latest \
   VpcId=vpc-12345678 \
   SubnetIds=subnet-123,subnet-456 \
   TaskCpu=512 \
   TaskMemory=1024
   ```

### Parameter Selection Guide

- **ImageUri**: The URI of your ECR repository (without the tag)
- **ImageTag**: The tag of your Docker image (e.g., latest)
- **VpcId**: The ID of your VPC where the ECS service will be deployed
  - Find this in the AWS Console under VPC > Your VPCs
- **SubnetIds**: Comma-separated list of subnet IDs where the ECS tasks will run
  - Find these in the AWS Console under VPC > Subnets
  - Select at least two subnets in different Availability Zones for high availability
- **TaskCpu**: CPU units for the ECS task (recommended: 512 for this simple application)
- **TaskMemory**: Memory (in MiB) for the ECS task (recommended: 1024 for this simple application)

### Accessing the Deployed Application

After the CloudFormation stack is successfully created, you can access your application using the ALB DNS name:

1. Find the ALB DNS name in the CloudFormation stack outputs:
   ```bash
   aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs --query "Stacks[0].Outputs[?OutputKey=='LoadBalancerDNS'].OutputValue" --output text
   ```

2. Access your application:
   ```
   http://<ALB-DNS-Name>
   ```

### Cleaning Up

To delete the CloudFormation stack and all associated resources:
```bash
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs
```