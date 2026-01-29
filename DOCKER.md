# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building, running, and deploying the containerized Node.js application.

## Application Overview

- **Application Type:** Node.js HTTP Server
- **Port:** 3000
- **Response:** "Hello World!" to all HTTP requests
- **Base Image:** Amazon Linux 2023 with Node.js 18

## Prerequisites

- Docker installed on your system
- AWS CLI configured (for ECR deployment)

## Building the Docker Image

To build the Docker image locally:

```bash
docker build -t simple-nodejs-app .
```

## Running the Container Locally

To run the container and expose port 3000:

```bash
docker run -p 3000:3000 simple-nodejs-app
```

The application will be accessible at `http://localhost:3000`

### Testing the Application

Once the container is running, test it with:

```bash
# Using curl
curl http://localhost:3000

# Expected output: Hello World!
```

Or open your web browser and navigate to `http://localhost:3000`

## Stopping the Container

To stop the running container:

```bash
# Find the container ID
docker ps

# Stop the container
docker stop <container-id>
```

## Container Details

### Modified Files

The following change was made to enable container networking:
- **index.js**: Changed hostname from `127.0.0.1` to `0.0.0.0` to allow external access to the containerized application

### Security Features

- Runs as non-root user (`appuser`)
- Minimal base image (Amazon Linux 2023)
- No unnecessary dependencies
- Optimized with `.dockerignore`

### Image Specifications

- **Base Image:** public.ecr.aws/amazonlinux/amazonlinux:2023
- **Node.js Version:** 18.x
- **User:** appuser (non-root)
- **Working Directory:** /app
- **Exposed Port:** 3000

## Troubleshooting

### Port Already in Use

If you see an error like `port is already allocated`:

```bash
# Use a different host port
docker run -p 8080:3000 simple-nodejs-app

# Access at http://localhost:8080
```

### Container Exits Immediately

Check the container logs:

```bash
docker logs <container-id>
```

### Permission Issues

Ensure Docker daemon is running and you have proper permissions:

```bash
# Check Docker status
docker info
```

## Additional Commands

### View Container Logs

```bash
docker logs <container-id>
```

### Execute Commands in Running Container

```bash
docker exec -it <container-id> /bin/bash
```

### Remove Container

```bash
docker rm <container-id>
```

### Remove Image

```bash
docker rmi simple-nodejs-app
```

## Deploying to AWS ECS

After successful local testing, you can deploy your containerized application to AWS ECS using either CloudFormation or Terraform.

### Option 1: Deploy with CloudFormation

CloudFormation templates have been generated in the `cloudformation-templates/` directory.

#### Prerequisites
- AWS CLI configured with appropriate credentials
- Existing VPC with private subnets
- Container image pushed to Amazon ECR
- Route table IDs for S3 Gateway endpoint (required for ECR image layer downloads)

#### Deployment Steps

1. **Review the parameters file:**
   ```bash
   cat cloudformation-templates/parameters.json
   ```

2. **Update the parameters** with your specific values (VPC ID, subnet IDs, image URI, etc.)

3. **Deploy the stack:**
   ```bash
   aws cloudformation create-stack \
     --stack-name simple-nodejs-app-ecs \
     --template-body file://cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
     --parameters file://cloudformation-templates/parameters.json \
     --capabilities CAPABILITY_NAMED_IAM
   ```

4. **Monitor deployment:**
   ```bash
   aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs
   ```

5. **Get the Load Balancer DNS (if ALB is enabled):**
   ```bash
   aws cloudformation describe-stacks \
     --stack-name simple-nodejs-app-ecs \
     --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
     --output text
   ```

#### Key Parameters

- **ImageUri**: ECR repository URI (e.g., `123456789012.dkr.ecr.us-east-1.amazonaws.com/atx-container-repo`)
- **ImageTag**: Image tag (e.g., `aws_transform_116d0`)
- **VpcId**: Your VPC ID
- **PrivateSubnetIds**: Comma-separated list of private subnet IDs
- **TaskCpu**: Recommended `256` (0.25 vCPU)
- **TaskMemory**: Recommended `512` MB
- **ContainerPort**: `3000`
- **CreateALB**: Set to `true` to create an Application Load Balancer
- **RouteTableIds**: Required - Route table IDs for S3 Gateway endpoint

For detailed information, see `cloudformation-templates/README.md`

### Option 2: Deploy with Terraform

Terraform configuration files have been generated in the `terraform/` directory.

#### Prerequisites
- Terraform >= 1.0 installed
- AWS CLI configured with appropriate credentials
- Existing VPC with private subnets
- Container image pushed to Amazon ECR

#### Deployment Steps

1. **Navigate to the terraform directory:**
   ```bash
   cd terraform
   ```

2. **Initialize Terraform:**
   ```bash
   terraform init
   ```

3. **Create a `terraform.tfvars` file** with your configuration:
   ```hcl
   app_name           = "simple-nodejs-app"
   image_uri          = "123456789012.dkr.ecr.us-east-1.amazonaws.com/atx-container-repo"
   image_tag          = "aws_transform_116d0"
   vpc_id             = "vpc-12345678"
   private_subnet_ids = ["subnet-12345678", "subnet-87654321"]
   public_subnet_ids  = ["subnet-public1", "subnet-public2"]
   
   # Application Configuration
   container_port     = 3000
   desired_count      = 1
   task_cpu           = 256
   task_memory        = 512
   health_check_path  = "/"
   
   # Load Balancer (optional)
   create_alb              = false
   enable_alb_public_access = false
   ```

4. **Plan the deployment:**
   ```bash
   export AWS_REGION="us-east-1"
   terraform plan
   ```

5. **Apply the configuration:**
   ```bash
   terraform apply
   ```

6. **Get outputs:**
   ```bash
   terraform output
   ```

For detailed information, see `terraform/README.md`

### Recommended Resource Allocation

Based on the application analysis:
- **CPU**: 256 units (0.25 vCPU) - Sufficient for a simple Node.js HTTP server
- **Memory**: 512 MB - Adequate for Node.js runtime with no external dependencies
- **Desired Count**: 1 task (can be increased for high availability)

### Security Features in Deployment Templates

Both CloudFormation and Terraform templates include:
- ✅ **Secure-by-default architecture** with no public access by default
- ✅ **VPC Endpoints** for secure AWS service access (ECR, CloudWatch, S3)
- ✅ **Least-privilege security groups**
- ✅ **CloudWatch Logs with KMS encryption**
- ✅ **Optional Application Load Balancer** (can be enabled if needed)
- ✅ **S3 bucket for ALB access logs** (when ALB is enabled)

## Next Steps

After deployment:
1. Monitor your application through CloudWatch Logs
2. Set up CloudWatch Alarms for monitoring
3. Configure auto-scaling policies if needed
4. Set up CI/CD pipeline for automated deployments
