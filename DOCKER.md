# Docker Containerization Guide

This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Table of Contents
- [Prerequisites](#prerequisites)
- [Building the Docker Image](#building-the-docker-image)
- [Running the Container Locally](#running-the-container-locally)
- [Testing the Application](#testing-the-application)
- [Stopping the Container](#stopping-the-container)
- [Deploying to AWS ECS](#deploying-to-aws-ecs)
- [Troubleshooting](#troubleshooting)

## Prerequisites

- Docker installed on your system
- AWS CLI configured (for AWS deployment)
- Access to AWS ECR (Elastic Container Registry)

## Building the Docker Image

Build the Docker image from the Dockerfile:

```bash
docker build -t simple-nodejs-server:latest .
```

To build with a specific tag:

```bash
docker build -t simple-nodejs-server:v1.0.0 .
```

## Running the Container Locally

### Basic Run

Run the container and expose port 3000:

```bash
docker run -d -p 3000:3000 --name simple-server simple-nodejs-server:latest
```

### Run with Custom Port Mapping

Map container port 3000 to a different host port (e.g., 8080):

```bash
docker run -d -p 8080:3000 --name simple-server simple-nodejs-server:latest
```

### Run in Foreground (with logs)

To see the application logs in real-time:

```bash
docker run -p 3000:3000 --name simple-server simple-nodejs-server:latest
```

## Testing the Application

Once the container is running, test the application:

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

### Check Container Health

The container includes a health check. View the health status:

```bash
docker ps
```

Look for the `STATUS` column which will show health status like `Up X minutes (healthy)`.

### View Container Logs

```bash
docker logs simple-server
```

To follow logs in real-time:

```bash
docker logs -f simple-server
```

## Stopping the Container

Stop the running container:

```bash
docker stop simple-server
```

Remove the stopped container:

```bash
docker rm simple-server
```

Stop and remove in one command:

```bash
docker rm -f simple-server
```

## Deploying to AWS ECS

### Step 1: Push Image to Amazon ECR

#### 1.1 Authenticate Docker to ECR

```bash
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-1.amazonaws.com
```

Replace `<account-id>` with your AWS account ID and `us-east-1` with your region.

#### 1.2 Tag the Image

```bash
docker tag simple-nodejs-server:latest <account-id>.dkr.ecr.us-east-1.amazonaws.com/test:latest
```

#### 1.3 Push to ECR

```bash
docker push <account-id>.dkr.ecr.us-east-1.amazonaws.com/test:latest
```

### Step 2: Deploy Using CloudFormation

Deploy the application to ECS using the generated CloudFormation template:

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-server-ecs-infrastructure.json \
  --stack-name simple-nodejs-server-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=<account-id>.dkr.ecr.us-east-1.amazonaws.com/test \
  ImageTag=latest \
  VpcId=vpc-xxxxxxxx \
  SubnetIds=subnet-xxxxx,subnet-yyyyy \
  TaskCpu=256 \
  TaskMemory=512
```

### Alternative: Deploy Using Terraform

If you prefer Terraform, you can use the generated Terraform configuration:

```bash
# Navigate to the terraform directory
cd terraform

# Copy and edit the variables file
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your specific values

# Initialize Terraform
terraform init

# Review the deployment plan
terraform plan

# Apply the configuration
terraform apply
```

Required Terraform variables (edit in `terraform.tfvars`):
- `image_uri`: Your ECR repository URI with tag
- `vpc_id`: Your VPC ID
- `subnet_ids`: List of subnet IDs
- `task_cpu`: CPU units (default: 256)
- `task_memory`: Memory in MB (default: 512)

#### Parameter Selection Guide:

- **ImageUri**: Your ECR repository URI (without the tag)
  - Format: `<account-id>.dkr.ecr.<region>.amazonaws.com/<repository-name>`
  - Example: `123456789012.dkr.ecr.us-east-1.amazonaws.com/test`

- **ImageTag**: The tag of your Docker image
  - Example: `latest`, `v1.0.0`, or `aws_transform_9e5c1`

- **VpcId**: Your VPC ID where ECS tasks will run
  - Find in AWS Console: VPC Dashboard → Your VPCs
  - Format: `vpc-xxxxxxxxxxxxxxxxx`

- **SubnetIds**: Comma-separated list of subnet IDs (at least 2 in different AZs recommended)
  - Find in AWS Console: VPC Dashboard → Subnets
  - Format: `subnet-xxxxx,subnet-yyyyy`
  - Use public subnets if you want internet access, or private subnets with NAT gateway

- **TaskCpu**: CPU units for the ECS task (1 vCPU = 1024 units)
  - Recommended: `256` (0.25 vCPU) - sufficient for this lightweight application
  - Options: 256, 512, 1024, 2048, 4096

- **TaskMemory**: Memory in MB for the ECS task
  - Recommended: `512` MB - sufficient for this Node.js application
  - Options: 512, 1024, 2048, 4096, 8192
  - Must be compatible with TaskCpu (see [AWS ECS Task Size Documentation](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task-cpu-memory-error.html))

#### Optimal Values for This Application:
```bash
TaskCpu=256
TaskMemory=512
```

This configuration provides:
- 0.25 vCPU (256 units)
- 512 MB RAM
- Cost-effective for a simple Node.js HTTP server
- Sufficient resources for handling moderate traffic

### Step 3: Verify Deployment

Check the CloudFormation stack status:

```bash
aws cloudformation describe-stacks --stack-name simple-nodejs-server-ecs
```

Get the Application Load Balancer URL from the stack outputs:

```bash
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-server-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerUrl`].OutputValue' \
  --output text
```

Test the deployed application:

```bash
curl http://<load-balancer-url>
```

## Container Configuration

### Exposed Ports
- **3000**: HTTP server port

### Health Check
- **Endpoint**: `http://localhost:3000`
- **Interval**: 30 seconds
- **Timeout**: 3 seconds
- **Start Period**: 5 seconds
- **Retries**: 3

### User
- Runs as non-root user `appuser` for security

## Troubleshooting

### Container Won't Start

Check container logs:
```bash
docker logs simple-server
```

### Port Already in Use

If port 3000 is already in use, map to a different port:
```bash
docker run -d -p 8080:3000 --name simple-server simple-nodejs-server:latest
```

### Permission Denied Errors

Ensure Docker daemon is running and you have proper permissions:
```bash
sudo systemctl start docker
sudo usermod -aG docker $USER
```

### Container Exits Immediately

Run in foreground to see error messages:
```bash
docker run -p 3000:3000 simple-nodejs-server:latest
```

### Health Check Failing

Inspect the health check status:
```bash
docker inspect --format='{{json .State.Health}}' simple-server | jq
```

### AWS ECS Deployment Issues

1. **Task fails to start**: Check ECS task logs in CloudWatch
2. **Cannot pull image**: Verify ECR permissions and image URI
3. **Health check failing**: Ensure security groups allow traffic on port 3000
4. **Task stops immediately**: Check CloudWatch logs for application errors

## Image Details

- **Base Image**: Amazon Linux 2023
- **Node.js Version**: 18.x
- **Application Port**: 3000
- **Working Directory**: /app
- **User**: appuser (non-root)

## Security Best Practices

✅ Runs as non-root user  
✅ Minimal base image (Amazon Linux 2023)  
✅ No unnecessary packages installed  
✅ Health checks enabled  
✅ .dockerignore to exclude sensitive files  

## Additional Resources

- [Docker Documentation](https://docs.docker.com/)
- [Amazon ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [Amazon ECR Documentation](https://docs.aws.amazon.com/ecr/)
- [AWS CloudFormation Documentation](https://docs.aws.amazon.com/cloudformation/)

## Support

For issues or questions about the containerization:
- Review the application logs: `docker logs simple-server`
- Check Docker daemon status: `systemctl status docker`
- Verify network connectivity: `docker network ls`
