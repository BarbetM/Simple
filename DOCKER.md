# Docker Instructions for Simple Node.js Application

This document provides instructions for building and running the containerized Node.js application.

## Prerequisites

- Docker installed on your system
- Access to the application source code

## Application Details

- **Application Type:** Node.js HTTP Server
- **Port:** 3000
- **Base Image:** Amazon Linux 2023
- **Node.js Version:** 18.x

## Building the Docker Image

To build the Docker image, run the following command from the repository root:

```bash
docker build -t simple-nodejs-app .
```

This will:
- Use Amazon Linux 2023 as the base image
- Install Node.js 18
- Create a non-root user (appuser) for security
- Copy the application files
- Expose port 3000

## Running the Container

### Basic Run Command

To run the container:

```bash
docker run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app
```

### Run with Logs Visible

To run the container and see the logs:

```bash
docker run -p 3000:3000 --name simple-nodejs-app simple-nodejs-app
```

### Command Explanation

- `-d`: Run container in detached mode (background)
- `-p 3000:3000`: Map port 3000 from the container to port 3000 on the host
- `--name simple-nodejs-app`: Assign a name to the container
- `simple-nodejs-app`: The image name to use

## Verifying the Application

Once the container is running, you can verify it's working by:

### Using curl

```bash
curl http://localhost:3000
```

Expected output:
```
Hello World!
```

### Using a Web Browser

Open your browser and navigate to:
```
http://localhost:3000
```

You should see "Hello World!" displayed.

## Container Management

### View Running Containers

```bash
docker ps
```

### View Container Logs

```bash
docker logs simple-nodejs-app
```

### Stop the Container

```bash
docker stop simple-nodejs-app
```

### Start a Stopped Container

```bash
docker start simple-nodejs-app
```

### Remove the Container

```bash
docker rm simple-nodejs-app
```

### Remove the Image

```bash
docker rmi simple-nodejs-app
```

## Troubleshooting

### Port Already in Use

If you get an error that port 3000 is already in use:

1. Check what's using the port:
   ```bash
   lsof -i :3000
   ```

2. Either stop the process using that port, or map to a different host port:
   ```bash
   docker run -d -p 8080:3000 --name simple-nodejs-app simple-nodejs-app
   ```
   Then access the application at `http://localhost:8080`

### Container Exits Immediately

Check the container logs:
```bash
docker logs simple-nodejs-app
```

### Cannot Access Application

Ensure the container is running:
```bash
docker ps
```

Check if the port mapping is correct:
```bash
docker port simple-nodejs-app
```

## Security Features

The Dockerfile implements several security best practices:

- **Non-root user:** The application runs as `appuser`, not root
- **Minimal base image:** Uses Amazon Linux 2023
- **Clean package cache:** Removes package manager cache to reduce image size
- **Specific port exposure:** Only exposes port 3000

## Image Details

- **Base Image:** public.ecr.aws/amazonlinux/amazonlinux:2023
- **Node.js Version:** 18.20.8
- **Application User:** appuser (non-root)
- **Working Directory:** /app
- **Exposed Port:** 3000

## Deploying to AWS ECS

### CloudFormation Deployment

CloudFormation templates have been generated in the `cloudformation-templates/` directory.

#### Prerequisites for ECS Deployment

1. AWS CLI configured with appropriate credentials
2. Existing VPC with private subnets (and public subnets if enabling public access)
3. Container image pushed to Amazon ECR
4. Route table IDs for your private subnets (required for ECR access via VPC endpoints)

#### Step 1: Push Image to ECR

First, push your Docker image to Amazon ECR:

```bash
# Authenticate Docker to ECR
aws ecr get-login-password --region us-west-2 | docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-west-2.amazonaws.com

# Tag your image
docker tag simple-nodejs-app:latest 123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app:latest

# Push to ECR
docker push 123456789012.dkr.ecr.us-west-2.amazonaws.com/simple-nodejs-app:latest
```

#### Step 2: Update Parameters

Edit `cloudformation-templates/parameters.json` with your values:

- **AppName**: Your application name (e.g., "simple-nodejs-app")
- **ImageUri**: Your ECR repository URI (without the tag)
- **ImageTag**: The image tag you pushed (e.g., "latest")
- **VpcId**: Your VPC ID (e.g., "vpc-12345678")
- **PrivateSubnetIds**: Comma-separated list of private subnet IDs
- **PublicSubnetIds**: Comma-separated list of public subnet IDs (if using public ALB)
- **VpcCidr**: Your VPC CIDR block (e.g., "10.0.0.0/16")
- **RouteTableIds**: Comma-separated list of route table IDs for your private subnets
- **CreateALB**: Set to "true" to create an Application Load Balancer
- **EnableALBPublicAccess**: Set to "true" to make the ALB internet-facing
- **TaskCpu**: CPU units (256 = 0.25 vCPU) - recommended: 256
- **TaskMemory**: Memory in MB - recommended: 512

#### Step 3: Deploy with CloudFormation

```bash
# Navigate to the cloudformation-templates directory
cd cloudformation-templates

# Validate the template
aws cloudformation validate-template \
  --template-body file://simple-nodejs-app-ecs-infrastructure.json

# Deploy the stack
aws cloudformation create-stack \
  --stack-name simple-nodejs-app-ecs \
  --template-body file://simple-nodejs-app-ecs-infrastructure.json \
  --parameters file://parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-west-2

# Monitor deployment progress
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-app-ecs \
  --region us-west-2
```

#### Step 4: Access Your Application

**For Private Deployment (default):**
Access via VPC resources, VPN, or AWS Direct Connect.

**For Public Deployment (if CreateALB = true and EnableALBPublicAccess = true):**

```bash
# Get the Load Balancer DNS name
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-app-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text \
  --region us-west-2
```

Then access your application at: `http://<LoadBalancerDNS>`

### Terraform Deployment

Terraform templates have been generated in the `terraform/` directory. See `terraform/README.md` for detailed instructions.

#### Quick Start with Terraform

```bash
# Navigate to the terraform directory
cd terraform

# Copy and customize the variables file
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply the configuration
terraform apply
```

### Recommended Resource Settings

For this simple Node.js application:

- **TaskCpu**: 256 (0.25 vCPU) - Sufficient for light to moderate traffic
- **TaskMemory**: 512 MB - Adequate for the application's memory footprint
- **DesiredCount**: 1 - Start with one task, scale as needed

You can adjust these values based on your traffic patterns and performance requirements.

## Additional Notes

- The application has been modified to listen on `0.0.0.0` instead of `127.0.0.1` to allow external access from outside the container
- No external dependencies are required - the application uses only Node.js built-in modules
- The `.dockerignore` file excludes unnecessary files from the build context to optimize build time
- The CloudFormation template uses a **secure-by-default** architecture with VPC endpoints for private AWS service access
- Both CloudFormation and Terraform templates support optional Application Load Balancer creation
