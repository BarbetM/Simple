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
- AWS CLI (for deployment to ECS)

## Building the Docker Image

```bash
# Build the Docker image
docker build -t simple-nodejs-app .

# Or using Finch
finch build -t simple-nodejs-app .
```

## Running the Container Locally

### Using Docker

```bash
# Run the container
docker run -d -p 3000:3000 --name simple-nodejs simple-nodejs-app

# Check if the container is running
docker ps

# View container logs
docker logs simple-nodejs

# Test the application
curl http://localhost:3000
# Expected response: Hello World!

# Stop the container
docker stop simple-nodejs

# Remove the container
docker rm simple-nodejs
```

### Using Finch

```bash
# Run the container
finch run -d -p 3000:3000 --name simple-nodejs simple-nodejs-app

# Check if the container is running
finch ps

# View container logs
finch logs simple-nodejs

# Test the application
curl http://localhost:3000
# Expected response: Hello World!

# Stop the container
finch stop simple-nodejs

# Remove the container
finch rm simple-nodejs
```

## Container Details

### Security Features
- ✅ Runs as non-root user (`appuser`)
- ✅ Minimal base image (Amazon Linux 2023)
- ✅ Only necessary packages installed
- ✅ Proper file ownership and permissions

### Network Configuration
- **Internal Port**: 3000
- **Protocol**: HTTP
- **Binding**: 0.0.0.0 (container-friendly)
- **Health Check**: Application responds to HTTP requests

### Resource Requirements
- **CPU**: Minimal (single-threaded Node.js app)
- **Memory**: ~50-100MB (Node.js runtime + application)
- **Storage**: ~200MB (base image + Node.js)

## Troubleshooting

### Common Issues

1. **Port already in use**
   ```bash
   # Check what's using port 3000
   lsof -i :3000
   
   # Use a different port
   docker run -d -p 8080:3000 --name simple-nodejs simple-nodejs-app
   ```

2. **Container won't start**
   ```bash
   # Check container logs
   docker logs simple-nodejs
   
   # Run interactively for debugging
   docker run -it --rm simple-nodejs-app /bin/bash
   ```

3. **Application not responding**
   ```bash
   # Verify container is running
   docker ps
   
   # Check if port is properly mapped
   docker port simple-nodejs
   
   # Test from inside container
   docker exec simple-nodejs curl http://localhost:3000
   ```

## Development

### Modifying the Application

1. Edit `index.js` to make changes
2. Rebuild the Docker image
3. Run the new container

### Environment Variables

The application currently uses hardcoded values. To make it configurable:

```javascript
const port = process.env.PORT || 3000;
const hostname = process.env.HOSTNAME || '0.0.0.0';
```

Then run with environment variables:
```bash
docker run -d -p 3000:3000 -e PORT=3000 -e HOSTNAME=0.0.0.0 simple-nodejs-app
```

## Production Deployment

For production deployment to AWS ECS, see the CloudFormation template and deployment instructions below.

### Deploy with CloudFormation

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file myapp-ecs-infrastructure.json \
  --stack-name myapp-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_da2ab \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=512 \
  TaskMemory=1024
```

### Parameter Selection Guide

- **ImageUri**: Your ECR repository URI (format: `account-id.dkr.ecr.region.amazonaws.com/repository-name`)
- **ImageTag**: Docker image tag (e.g., `latest`, `v1.0.0`, or build-specific tag)
- **VpcId**: Your VPC ID where ECS tasks will run
- **SubnetIds**: Comma-separated list of subnet IDs (use private subnets for security)
- **TaskCpu**: CPU units (512 = 0.5 vCPU, 1024 = 1 vCPU) - **Recommended: 512**
- **TaskMemory**: Memory in MB - **Recommended: 1024**

### Optimal Resource Settings

For this simple Node.js application:
- **TaskCpu**: 512 (0.5 vCPU) - sufficient for lightweight HTTP server
- **TaskMemory**: 1024 MB - provides adequate memory for Node.js runtime and application

## Security Considerations

- Application runs as non-root user
- Minimal attack surface with Amazon Linux 2023 base image
- No sensitive data in container image
- Consider using AWS Secrets Manager for any future configuration secrets
- Enable VPC Flow Logs and CloudTrail for monitoring
- Use Application Load Balancer with HTTPS in production

## Monitoring and Logging

- Container logs are available via `docker logs` or ECS CloudWatch Logs
- Application responds to HTTP health checks on port 3000
- Consider adding structured logging for production use
- Monitor container resource usage with CloudWatch Container Insights
## AWS ECS Deployment

### CloudFormation Template

The CloudFormation template `cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json` has been generated to deploy this application to AWS ECS (Elastic Container Service).

### Deployment Command

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_da2ab \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=512 \
  TaskMemory=1024
```

### Parameter Selection Guide

**Required Parameters:**

1. **ImageUri** - Your ECR repository URI
   - Format: `account-id.dkr.ecr.region.amazonaws.com/repository-name`
   - Example: `516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple`
   - Find in AWS Console: ECR → Repositories → Select your repository → Copy URI

2. **ImageTag** - Docker image tag
   - Example: `aws_transform_da2ab`, `latest`, `v1.0.0`
   - Use specific tags for production deployments

3. **VpcId** - Your VPC ID where ECS tasks will run
   - Format: `vpc-xxxxxxxxx`
   - Find in AWS Console: VPC → Your VPCs → Select VPC → Copy VPC ID

4. **SubnetIds** - Comma-separated list of subnet IDs
   - Format: `subnet-123,subnet-456`
   - Recommendation: Use private subnets for security
   - Find in AWS Console: VPC → Subnets → Select subnets → Copy Subnet IDs

**Resource Configuration:**

5. **TaskCpu** - CPU units for the ECS task
   - **Recommended for this app: 512** (0.5 vCPU)
   - Options: 256, 512, 1024, 2048, 4096
   - 512 is optimal for this lightweight Node.js HTTP server

6. **TaskMemory** - Memory in MB for the ECS task
   - **Recommended for this app: 1024** (1 GB)
   - Must be compatible with CPU selection
   - 1024 MB provides adequate memory for Node.js runtime

### Pre-deployment Checklist

Before deploying, ensure you have:

- [ ] AWS CLI configured with appropriate permissions
- [ ] Docker image pushed to ECR repository
- [ ] VPC and subnets identified
- [ ] IAM permissions for CloudFormation, ECS, and ECR

### Post-deployment

After successful deployment, you can:

1. **Access the Application Load Balancer URL** (provided in CloudFormation outputs)
2. **Monitor the service** in ECS Console
3. **View logs** in CloudWatch Logs
4. **Scale the service** by updating the desired count

### Cleanup

To remove all resources:

```bash
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs
```

**Note**: This will delete all resources created by the CloudFormation template, including the ECS service, task definition, and load balancer.