# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building and running the containerized Node.js application.

## Prerequisites

- Docker installed on your system
- Access to the application source code

## Building the Docker Image

To build the Docker image, run the following command from the root directory of the project:

```bash
docker build -t simple-nodejs-app .
```

This command will:
- Use Amazon Linux 2023 as the base image
- Install Node.js 18
- Create a non-root user (appuser) for security
- Copy the application files
- Configure the container to run on port 3000

## Running the Container

To run the containerized application:

```bash
docker run -d -p 3000:3000 --name simple-nodejs-app simple-nodejs-app
```

### Command Explanation:
- `-d`: Run container in detached mode (background)
- `-p 3000:3000`: Map port 3000 from the container to port 3000 on your host
- `--name simple-nodejs-app`: Assign a name to the container
- `simple-nodejs-app`: The image name to use

## Accessing the Application

Once the container is running, you can access the application:

- **Web Browser**: Navigate to `http://localhost:3000`
- **cURL**: `curl http://localhost:3000`

Expected response:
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
docker logs simple-nodejs-app
```

### Stop the Container
```bash
docker stop simple-nodejs-app
```

### Start the Container Again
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

## Application Details

- **Base Image**: public.ecr.aws/amazonlinux/amazonlinux:2023
- **Node.js Version**: 18.x
- **Application Port**: 3000
- **Entry Point**: index.js
- **User**: appuser (non-root for security)

## Security Features

- Runs as non-root user (appuser)
- Minimal base image (Amazon Linux 2023)
- No unnecessary dependencies
- Exposed port limited to application needs

## Troubleshooting

### Port Already in Use
If you see an error about port 3000 being in use:
```bash
# Use a different host port
docker run -d -p 8080:3000 --name simple-nodejs-app simple-nodejs-app
# Access via http://localhost:8080
```

### Container Won't Start
Check the logs:
```bash
docker logs simple-nodejs-app
```

### Permission Issues
The application runs as a non-root user (appuser) for security. If you encounter permission issues, verify file ownership in the Dockerfile.

## Deploying to AWS ECS

### CloudFormation Deployment

CloudFormation templates have been generated in the `cloudformation-templates/` directory. To deploy using AWS CLI:

```bash
# Deploy the infrastructure stack
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
    ImageUri=<YOUR_ECR_REPOSITORY_URI> \
    ImageTag=aws_transform_d7460 \
    VpcId=<YOUR_VPC_ID> \
    SubnetIds=<SUBNET_ID_1>,<SUBNET_ID_2> \
    TaskCpu=256 \
    TaskMemory=512
```

#### Parameter Selection Guide:

- **ImageUri**: Your ECR repository URI (e.g., `123456789012.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-app`)
- **ImageTag**: The Docker image tag (default: `aws_transform_d7460`)
- **VpcId**: Your VPC ID where the ECS service will run (e.g., `vpc-12345678`)
- **SubnetIds**: Comma-separated list of subnet IDs (e.g., `subnet-123,subnet-456`)
- **TaskCpu**: CPU units for the task (256 = 0.25 vCPU) - Recommended: **256**
- **TaskMemory**: Memory in MB for the task - Recommended: **512**

#### Optimal Resource Values:
For this lightweight Node.js application:
- **TaskCpu**: 256 (0.25 vCPU) - Sufficient for a simple HTTP server
- **TaskMemory**: 512 MB - Adequate for Node.js runtime and application

### Terraform Deployment

Terraform configuration files have been generated in the `terraform/` directory. To deploy:

```bash
# Navigate to the terraform directory
cd terraform

# Initialize Terraform
terraform init

# Review the planned changes
terraform plan \
  -var="image_uri=<YOUR_ECR_REPOSITORY_URI>" \
  -var="image_tag=aws_transform_d7460" \
  -var="vpc_id=<YOUR_VPC_ID>" \
  -var="subnet_ids=<SUBNET_ID_1>,<SUBNET_ID_2>"

# Apply the configuration
terraform apply \
  -var="image_uri=<YOUR_ECR_REPOSITORY_URI>" \
  -var="image_tag=aws_transform_d7460" \
  -var="vpc_id=<YOUR_VPC_ID>" \
  -var="subnet_ids=<SUBNET_ID_1>,<SUBNET_ID_2>"
```

### Deployment Prerequisites:

1. **Push Docker Image to ECR**: Before deploying, push your Docker image to Amazon ECR
2. **AWS Credentials**: Ensure AWS CLI is configured with appropriate credentials
3. **VPC and Subnets**: Have a VPC with at least 2 subnets in different availability zones
4. **IAM Permissions**: Ensure you have permissions to create ECS, IAM, and networking resources

## Notes

- The application has been modified to listen on `0.0.0.0` instead of `127.0.0.1` to be accessible from outside the container
- No external dependencies are required - the application uses only Node.js built-in modules
- The container is optimized for production use with security best practices
- CloudFormation and Terraform templates are provided for easy deployment to AWS ECS
