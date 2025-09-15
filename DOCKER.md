# Docker Instructions for Simple Node.js Application

This document provides instructions for building, running, and deploying the containerized version of the Simple Node.js application.

## Prerequisites

- Docker installed on your system
- AWS CLI (for deployment to AWS)

## Building the Docker Image

To build the Docker image locally:

```bash
docker build -t simple-nodejs-app .
```

## Running the Docker Container Locally

To run the container locally:

```bash
docker run -p 3000:3000 simple-nodejs-app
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

## Environment Variables

The application supports the following environment variables:

- `HOST`: The hostname to bind to (default: 0.0.0.0)
- `PORT`: The port to listen on (default: 3000)

Example of running with custom port:

```bash
docker run -p 8080:8080 -e PORT=8080 simple-nodejs-app
```

## Pushing to Amazon ECR

1. Authenticate Docker to your Amazon ECR registry:
```bash
aws ecr get-login-password --region <region> | docker login --username AWS --password-stdin <aws-account-id>.dkr.ecr.<region>.amazonaws.com
```

2. Tag your image:
```bash
docker tag simple-nodejs-app:latest <aws-account-id>.dkr.ecr.<region>.amazonaws.com/madhura-test:latest
```

3. Push the image:
```bash
docker push <aws-account-id>.dkr.ecr.<region>.amazonaws.com/madhura-test:latest
```

## Deployment to AWS ECS

Instructions for deploying to AWS ECS using CloudFormation will be added after the CloudFormation template is generated.
## Deployment to AWS ECS using CloudFormation

The CloudFormation template `cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json` has been generated to deploy this application to AWS ECS.

### Parameters for Deployment

Before deploying, you'll need to gather the following information:

1. **ImageUri**: The URI of your ECR repository (e.g., `123456789012.dkr.ecr.us-west-2.amazonaws.com/madhura-test`)
2. **ImageTag**: The tag of your Docker image (e.g., `latest`)
3. **VpcId**: The ID of the VPC where you want to deploy the application (e.g., `vpc-12345678`)
4. **SubnetIds**: Comma-separated list of subnet IDs where the application will be deployed (e.g., `subnet-123,subnet-456`)
5. **TaskCpu**: CPU units for the ECS task (recommended: `256` or `512`)
6. **TaskMemory**: Memory (in MiB) for the ECS task (recommended: `512` or `1024`)

### How to Select Parameters

1. **ImageUri and ImageTag**: 
   - Get your ECR repository URI from the AWS ECR console
   - Use `latest` as the tag or specify a specific version tag

2. **VpcId**:
   - Run `aws ec2 describe-vpcs` to list available VPCs
   - Choose a VPC that has internet access

3. **SubnetIds**:
   - Run `aws ec2 describe-subnets --filters "Name=vpc-id,Values=<your-vpc-id>"` to list subnets in your VPC
   - Choose at least two subnets in different Availability Zones for high availability

4. **TaskCpu and TaskMemory**:
   - For this simple application, `256` CPU units and `512` MiB memory should be sufficient
   - For production, consider higher values based on expected load

### Deployment Command

Deploy the CloudFormation stack using the AWS CLI:

```bash
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=123456789012.dkr.ecr.us-west-2.amazonaws.com/madhura-test \
  ImageTag=latest \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

### Accessing the Deployed Application

After deployment completes successfully:

1. Go to the AWS CloudFormation console and select your stack
2. Go to the "Outputs" tab
3. Find the "LoadBalancerDNS" value - this is the URL where your application is accessible

### Monitoring the Application

You can monitor your application using:

1. **Amazon CloudWatch Logs**: View application logs
2. **Amazon CloudWatch Metrics**: Monitor resource utilization
3. **AWS ECS Console**: View task status and health

### Cleaning Up

To delete all resources created by the CloudFormation stack:

```bash
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs
```