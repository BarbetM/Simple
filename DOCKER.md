# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Application Overview

- **Application Type**: Simple Node.js HTTP Server
- **Port**: 3000
- **Response**: "Hello World!" to all HTTP requests
- **Base Image**: Amazon Linux 2023
- **Runtime**: Node.js (latest available in Amazon Linux 2023)

## Prerequisites

- Docker or Finch installed on your system
- AWS CLI (for deployment to ECS)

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

## Environment Variables

The application supports the following environment variables:

- `PORT`: Port number for the server (default: 3000)
- `HOST`: Host address to bind to (default: 0.0.0.0)

Example with custom port:

```bash
docker run -d -p 8080:8080 -e PORT=8080 --name simple-nodejs-app simple-nodejs-app
```

## Health Check

The container includes a built-in health check that:
- Runs every 30 seconds
- Has a 3-second timeout
- Allows 5 seconds for the application to start
- Retries up to 3 times before marking as unhealthy

Check container health status:

```bash
docker inspect --format='{{.State.Health.Status}}' simple-nodejs-app
```

## Security Features

- Runs as non-root user (`appuser`)
- Uses minimal Amazon Linux 2023 base image
- Only installs necessary dependencies
- Follows Docker security best practices

## Troubleshooting

### Container won't start
1. Check Docker/Finch is running
2. Verify port 3000 is not already in use
3. Check container logs: `docker logs simple-nodejs-app`

### Can't access the application
1. Verify the container is running: `docker ps`
2. Check port mapping is correct: `-p 3000:3000`
3. Test locally: `curl http://localhost:3000`
4. Check firewall settings if accessing from another machine

### Health check failing
1. Check application logs for errors
2. Verify the application is responding on port 3000
3. Check if the application started successfully

## File Structure

```
.
├── Dockerfile          # Container definition
├── .dockerignore      # Files to exclude from build context
├── index.js           # Main application file
├── readme.md          # Application documentation
└── DOCKER.md          # This file
```

## Next Steps

After successfully running the container locally, you can:

1. **Push to ECR**: Deploy the image to Amazon Elastic Container Registry
2. **Deploy to ECS**: Use the provided CloudFormation template to deploy to Amazon ECS
3. **Set up CI/CD**: Integrate with AWS CodePipeline for automated deployments

For deployment instructions, see the CloudFormation template section below.

---

## CloudFormation Deployment to ECS

Deploy with parameter overrides:

```bash
aws cloudformation deploy \
  --template-file myapp-ecs-infrastructure.json \
  --stack-name myapp-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_130b5 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

### Parameter Selection Guide:

- **ImageUri**: Your ECR repository URI (will be provided after pushing to ECR)
- **ImageTag**: Use `aws_transform_130b5` or your preferred tag
- **VpcId**: Your AWS VPC ID (find in AWS Console > VPC)
- **SubnetIds**: Comma-separated list of subnet IDs (preferably in different AZs)
- **TaskCpu**: Recommended 256 CPU units (0.25 vCPU) for this simple application
- **TaskMemory**: Recommended 512 MB memory for this simple application

### Finding AWS Resources:

1. **VPC ID**: AWS Console > VPC > Your VPCs
2. **Subnet IDs**: AWS Console > VPC > Subnets (select public subnets for internet access)
3. **ECR Repository**: Will be created during the ECR push step
## CloudFormation Template

The CloudFormation template has been generated at:
`cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`

This template creates:
- ECS Cluster
- ECS Service
- ECS Task Definition
- Application Load Balancer
- Security Groups
- IAM Roles and Policies
- Auto Scaling configuration

### Deployment Command

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_130b5 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

### Optimal Resource Configuration

For this simple Node.js application, the recommended settings are:
- **TaskCpu**: 256 (0.25 vCPU) - Sufficient for a simple HTTP server
- **TaskMemory**: 512 MB - Adequate memory for Node.js runtime and application

These settings provide good performance while keeping costs low for a simple "Hello World" application.

### Post-Deployment

After successful deployment, you can:
1. Find the Load Balancer DNS name in the CloudFormation stack outputs
2. Access your application via: `http://<load-balancer-dns-name>`
3. Monitor the application through AWS ECS Console
4. Scale the service up or down as needed

### Clean Up

To remove all resources:

```bash
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs
```