# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building and running the containerized Simple Node.js HTTP Server application.

## Prerequisites

- Docker or compatible container runtime (like Finch)
- Access to the application source code

## Building the Docker Image

To build the Docker image from the Dockerfile:

```bash
docker build -t simple-nodejs-app .
```

Or using Finch:
```bash
finch build -t simple-nodejs-app .
```

## Running the Container

### Basic Run Command

To run the container and expose it on port 3000:

```bash
docker run -p 3000:3000 simple-nodejs-app
```

Or using Finch:
```bash
finch run -p 3000:3000 simple-nodejs-app
```

### Run in Detached Mode

To run the container in the background:

```bash
docker run -d -p 3000:3000 --name simple-nodejs-server simple-nodejs-app
```

Or using Finch:
```bash
finch run -d -p 3000:3000 --name simple-nodejs-server simple-nodejs-app
```

### Custom Port Mapping

To run the container on a different host port (e.g., port 8080):

```bash
docker run -p 8080:3000 simple-nodejs-app
```

## Testing the Application

Once the container is running, you can test the application:

### Using curl
```bash
curl http://localhost:3000
```

### Using a web browser
Navigate to: `http://localhost:3000`

### Expected Response
```
Hello World!
```

## Container Management

### View Running Containers
```bash
docker ps
```

### View Container Logs
```bash
docker logs simple-nodejs-server
```

### Stop the Container
```bash
docker stop simple-nodejs-server
```

### Remove the Container
```bash
docker rm simple-nodejs-server
```

### Remove the Image
```bash
docker rmi simple-nodejs-app
```

## Docker Image Details

- **Base Image**: `public.ecr.aws/amazonlinux/amazonlinux:2023`
- **Node.js Version**: Latest available in Amazon Linux 2023 repositories
- **Application Port**: 3000
- **User**: Non-root user (`appuser`) for security
- **Working Directory**: `/app`

## Security Features

- Runs as non-root user (`appuser`)
- Minimal base image (Amazon Linux 2023)
- Only necessary files copied to container
- Proper file ownership and permissions

## Troubleshooting

### Port Already in Use
If you get a "port already in use" error:
1. Check what's using the port: `lsof -i :3000`
2. Stop the conflicting process or use a different port mapping

### Container Won't Start
1. Check the container logs: `docker logs <container-name>`
2. Verify the image was built successfully: `docker images`
3. Ensure no syntax errors in the Dockerfile

### Cannot Access Application
1. Verify the container is running: `docker ps`
2. Check port mapping is correct
3. Ensure firewall allows traffic on the mapped port

## Development Notes

The original application was modified during containerization:
- Changed hostname binding from `127.0.0.1` to `0.0.0.0` to allow external access
- Added proper user management for security
- Optimized for container environment

## Next Steps

For production deployment, consider:
- Using a reverse proxy (nginx, ALB)
- Implementing health checks
- Adding environment variable configuration
- Setting up logging and monitoring
- Using multi-stage builds for optimization
## AWS ECS Deployment

### CloudFormation Deployment

The application includes a CloudFormation template for deploying to Amazon ECS. The template is located at:
`cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`

#### Deploy with AWS CLI

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test \
  ImageTag=aws_transform_0f0dc \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=256 \
  TaskMemory=512
```

#### Parameter Selection Guide

**Required Parameters:**
- `ImageUri`: Your ECR repository URI (format: `account-id.dkr.ecr.region.amazonaws.com/repository-name`)
- `ImageTag`: The tag of your Docker image (e.g., `latest`, `v1.0.0`, or `aws_transform_0f0dc`)
- `VpcId`: The VPC ID where you want to deploy the ECS service
- `SubnetIds`: Comma-separated list of subnet IDs (use private subnets for security)

**Optional Parameters (with recommended values for this application):**
- `TaskCpu`: `256` (0.25 vCPU - sufficient for this simple application)
- `TaskMemory`: `512` (512 MB - adequate for Node.js HTTP server)

**To find your AWS resources:**

1. **VPC ID**: 
   ```bash
   aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==`Name`].Value|[0]]' --output table
   ```

2. **Subnet IDs**:
   ```bash
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID" --query 'Subnets[*].[SubnetId,AvailabilityZone,Tags[?Key==`Name`].Value|[0]]' --output table
   ```

3. **ECR Repository URI**:
   ```bash
   aws ecr describe-repositories --query 'repositories[*].[repositoryName,repositoryUri]' --output table
   ```

### Terraform Deployment

Terraform configuration files are available in the `terraform/` directory:

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

### Optimal Resource Configuration

For this simple Node.js HTTP server, the recommended ECS task configuration is:

- **CPU**: 256 (0.25 vCPU)
- **Memory**: 512 MB
- **Port**: 3000
- **Health Check**: HTTP GET on `/` expecting 200 status

This configuration provides adequate resources while maintaining cost efficiency for a basic HTTP server that responds with "Hello World!".