# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building and running the containerized Simple Node.js HTTP Server application.

## Prerequisites

- Docker installed on your system
- Access to the application source code

## Building the Docker Image

To build the Docker image, run the following command from the project root directory:

```bash
docker build -t simple-nodejs-app .
```

## Running the Container

### Basic Run Command

To run the container with default settings:

```bash
docker run -d -p 3000:3000 --name simple-nodejs-server simple-nodejs-app
```

### Run with Custom Port Mapping

To run the container and map it to a different host port (e.g., port 8080):

```bash
docker run -d -p 8080:3000 --name simple-nodejs-server simple-nodejs-app
```

### Run with Environment Variables

The application supports the `PORT` environment variable to change the internal port:

```bash
docker run -d -p 3000:8080 -e PORT=8080 --name simple-nodejs-server simple-nodejs-app
```

## Accessing the Application

Once the container is running, you can access the application:

- **Local access**: http://localhost:3000
- **Custom port**: http://localhost:8080 (if using port 8080)

The application will respond with:
```
Hello World!
```

## Container Management

### Check Container Status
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

## Health Check

The container includes a built-in health check that verifies the application is responding properly. You can check the health status:

```bash
docker inspect --format='{{.State.Health.Status}}' simple-nodejs-server
```

## Troubleshooting

### Container Won't Start
1. Check if the port is already in use:
   ```bash
   netstat -tulpn | grep :3000
   ```

2. Check container logs for errors:
   ```bash
   docker logs simple-nodejs-server
   ```

### Application Not Accessible
1. Verify the container is running:
   ```bash
   docker ps
   ```

2. Check port mapping:
   ```bash
   docker port simple-nodejs-server
   ```

3. Test connectivity:
   ```bash
   curl http://localhost:3000
   ```

### Permission Issues
The application runs as a non-root user (`appuser`) for security. If you encounter permission issues, ensure your files have appropriate permissions.

## Container Specifications

- **Base Image**: Amazon Linux 2023
- **Node.js Version**: 18.x
- **Application Port**: 3000 (configurable via PORT environment variable)
- **User**: appuser (non-root)
- **Working Directory**: /app
- **Health Check**: Enabled (30s interval)

## Security Features

- Runs as non-root user for enhanced security
- Minimal base image with only required packages
- Health checks for monitoring
- Proper file ownership and permissions

## Production Considerations

For production deployments, consider:

1. **Resource Limits**: Add CPU and memory limits
   ```bash
   docker run -d -p 3000:3000 --memory="256m" --cpus="0.5" simple-nodejs-app
   ```

2. **Restart Policy**: Add automatic restart
   ```bash
   docker run -d -p 3000:3000 --restart=unless-stopped simple-nodejs-app
   ```

3. **Logging**: Configure log drivers for centralized logging
4. **Monitoring**: Implement proper monitoring and alerting
5. **Load Balancing**: Use multiple container instances behind a load balancer

## AWS ECS Deployment

For AWS ECS deployment instructions, see the CloudFormation template section below.

---

*This containerized application was created using AWS Transform containerization service.*
## AWS ECS Deployment

### CloudFormation Deployment

The application includes a CloudFormation template for deploying to AWS ECS. The template is located at:
`cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`

#### Prerequisites for ECS Deployment

1. **AWS CLI configured** with appropriate permissions
2. **ECR Repository** - Push your Docker image to ECR first
3. **VPC and Subnets** - Existing VPC with public/private subnets
4. **IAM Permissions** - CloudFormation deployment permissions

#### Step 1: Push Image to ECR

First, push your Docker image to Amazon ECR:

```bash
# Get ECR login token
aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin 516268691411.dkr.ecr.us-west-2.amazonaws.com

# Tag your image
docker tag simple-nodejs-app:latest 516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple:aws_transform_a8f34

# Push to ECR
docker push 516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple:aws_transform_a8f34
```

#### Step 2: Deploy CloudFormation Stack

Deploy the CloudFormation template with the following command:

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple \
  ImageTag=aws_transform_a8f34 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=512 \
  TaskMemory=1024
```

#### Parameter Selection Guide

- **ImageUri**: Your ECR repository URI (without the tag)
- **ImageTag**: The specific image tag you pushed
- **VpcId**: Your existing VPC ID (find in AWS Console → VPC)
- **SubnetIds**: Comma-separated list of subnet IDs (public subnets recommended for ALB)
- **TaskCpu**: CPU units (256, 512, 1024, 2048, 4096)
- **TaskMemory**: Memory in MB (512, 1024, 2048, 3072, 4096, etc.)

#### Recommended Resource Settings

For this simple Node.js application:
- **TaskCpu**: 512 (0.5 vCPU)
- **TaskMemory**: 1024 (1 GB RAM)

For higher traffic:
- **TaskCpu**: 1024 (1 vCPU)
- **TaskMemory**: 2048 (2 GB RAM)

#### Step 3: Access Your Application

After successful deployment, the CloudFormation stack will output:
- **LoadBalancerDNS**: The Application Load Balancer DNS name
- **ServiceName**: The ECS service name

Access your application at: `http://<LoadBalancerDNS>/`

#### Step 4: Monitor Your Deployment

```bash
# Check stack status
aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs

# Check ECS service status
aws ecs describe-services --cluster simple-nodejs-app-cluster --services simple-nodejs-app-service

# View ECS task logs
aws logs tail /ecs/simple-nodejs-app --follow
```

### Terraform Deployment

Alternatively, you can use Terraform for deployment. The Terraform configuration files are located in the `terraform/` directory:

```bash
# Initialize Terraform
cd terraform
terraform init

# Plan deployment
terraform plan -var="image_uri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple" \
               -var="image_tag=aws_transform_a8f34" \
               -var="vpc_id=vpc-12345678" \
               -var="subnet_ids=[\"subnet-123\",\"subnet-456\"]"

# Apply deployment
terraform apply -var="image_uri=516268691411.dkr.ecr.us-west-2.amazonaws.com/matt-simple" \
                -var="image_tag=aws_transform_a8f34" \
                -var="vpc_id=vpc-12345678" \
                -var="subnet_ids=[\"subnet-123\",\"subnet-456\"]"
```

### Cleanup

To remove the deployed resources:

#### CloudFormation Cleanup
```bash
aws cloudformation delete-stack --stack-name simple-nodejs-app-ecs
```

#### Terraform Cleanup
```bash
cd terraform
terraform destroy
```

### Scaling and Updates

#### Update Application
1. Build and push new image with different tag
2. Update CloudFormation stack with new ImageTag parameter
3. ECS will perform rolling deployment automatically

#### Scale Service
```bash
# Scale to 3 tasks
aws ecs update-service --cluster simple-nodejs-app-cluster \
                       --service simple-nodejs-app-service \
                       --desired-count 3
```

### Cost Optimization

- Use **Fargate Spot** for non-production workloads
- Set appropriate **CPU and memory** limits
- Configure **auto-scaling** based on CPU/memory utilization
- Use **scheduled scaling** for predictable traffic patterns

---

*AWS ECS deployment templates generated by AWS Transform containerization service.*