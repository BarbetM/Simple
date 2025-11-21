# Docker Instructions for Simple Node.js HTTP Server

This document provides instructions for building and running the containerized Simple Node.js HTTP Server application.

## Prerequisites

- Docker installed on your system
- Access to the application source code

## Building the Docker Image

To build the Docker image, run the following command from the project root directory:

```bash
docker build -t simple-nodejs-server:latest .
```

This command will:
- Use the Dockerfile in the current directory
- Create a Docker image tagged as `simple-nodejs-server:latest`
- Install Node.js 18 (slim variant)
- Copy the application files
- Set up a non-root user (appuser) for security

## Running the Container

To run the containerized application:

```bash
docker run -d -p 3000:3000 --name simple-server simple-nodejs-server:latest
```

### Command Explanation:
- `-d`: Run container in detached mode (background)
- `-p 3000:3000`: Map port 3000 from the container to port 3000 on your host
- `--name simple-server`: Assign a name to the container
- `simple-nodejs-server:latest`: The image to run

## Accessing the Application

Once the container is running, you can access the application at:

```
http://localhost:3000
```

You can test it using:

**Web Browser:**
- Navigate to `http://localhost:3000`

**cURL:**
```bash
curl http://localhost:3000
```

**Expected Response:**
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
docker logs simple-server
```

### View Live Logs
```bash
docker logs -f simple-server
```

### Stop the Container
```bash
docker stop simple-server
```

### Start the Container Again
```bash
docker start simple-server
```

### Remove the Container
```bash
docker rm simple-server
```

### Remove the Image
```bash
docker rmi simple-nodejs-server:latest
```

## Application Details

- **Base Image:** public.ecr.aws/docker/library/node:18-slim
- **Application Port:** 3000
- **User:** appuser (non-root)
- **Working Directory:** /app
- **Entry Point:** node index.js

## Security Features

- Runs as non-root user (appuser) for enhanced security
- Minimal base image (slim variant) to reduce attack surface
- Only necessary files are copied to the container

## Troubleshooting

### Port Already in Use
If you get an error that port 3000 is already in use:

```bash
# Use a different host port
docker run -d -p 8080:3000 --name simple-server simple-nodejs-server:latest

# Access at http://localhost:8080
```

### Container Exits Immediately
Check the logs to see what went wrong:

```bash
docker logs simple-server
```

### Cannot Connect to Application
Ensure the container is running:

```bash
docker ps
```

If not listed, check stopped containers:

```bash
docker ps -a
```

## Modifications Made for Docker

The following change was made to the original `index.js` file to make it work in a Docker container:

- Changed `hostname` from `127.0.0.1` to `0.0.0.0` to allow connections from outside the container

## Deploying to AWS ECS

### CloudFormation Deployment

CloudFormation templates have been generated in the `cloudformation-templates/` directory. To deploy to AWS ECS:

#### Prerequisites
- AWS CLI configured with appropriate credentials
- Existing VPC with private subnets (and public subnets if enabling public access)
- Container image pushed to Amazon ECR
- Route table IDs for your private subnets (required for ECR access via S3 Gateway endpoint)

#### Deployment Steps

1. **Push your Docker image to ECR** (see "Pushing to Amazon ECR" section below)

2. **Update the parameters file** (`cloudformation-templates/parameters.json`) with your values:
   - `ImageUri`: Your ECR repository URI (e.g., `123456789012.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-server`)
   - `ImageTag`: Your image tag (e.g., `aws_transform_0f35a`)
   - `VpcId`: Your VPC ID (e.g., `vpc-12345678`)
   - `PrivateSubnetIds`: Comma-separated list of private subnet IDs (e.g., `subnet-123,subnet-456`)
   - `PublicSubnetIds`: Comma-separated list of public subnet IDs (required if enabling public ALB)
   - `VpcCidr`: Your VPC CIDR block (e.g., `10.0.0.0/16`)
   - `RouteTableIds`: Comma-separated list of route table IDs for your private subnets
   - `TaskCpu`: Recommended value: `256` (0.25 vCPU)
   - `TaskMemory`: Recommended value: `512` (512 MB)
   - `ContainerPort`: `3000` (already configured)
   - `CreateALB`: Set to `true` if you want a load balancer
   - `EnableALBPublicAccess`: Set to `true` for internet-facing ALB (requires `CreateALB = true`)

3. **Deploy the CloudFormation stack**:

```bash
# Navigate to the cloudformation-templates directory
cd cloudformation-templates

# Deploy the stack
aws cloudformation create-stack \
  --stack-name simple-nodejs-server-ecs \
  --template-body file://simple-nodejs-server-ecs-infrastructure.json \
  --parameters file://parameters.json \
  --capabilities CAPABILITY_NAMED_IAM \
  --region us-east-1
```

4. **Monitor the deployment**:

```bash
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-server-ecs \
  --region us-east-1
```

5. **Get the Load Balancer DNS** (if ALB was created):

```bash
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-server-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text \
  --region us-east-1
```

#### Selecting Parameters

**VPC and Subnets:**
- List your VPCs: `aws ec2 describe-vpcs`
- List subnets in a VPC: `aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID"`
- List route tables: `aws ec2 describe-route-tables --filters "Name=vpc-id,Values=YOUR_VPC_ID"`

**ECR Repository:**
- List ECR repositories: `aws ecr describe-repositories`

**Optimal Resource Values:**
- **TaskCpu**: `256` (0.25 vCPU) - Sufficient for this lightweight Node.js application
- **TaskMemory**: `512` MB - Adequate for the simple HTTP server with minimal memory footprint
- **DesiredCount**: `1` - Start with one task, scale up as needed

### Terraform Deployment

Terraform configuration files have been generated in the `terraform/` directory. To deploy to AWS ECS:

#### Prerequisites
- Terraform >= 1.0 installed
- AWS CLI configured with appropriate credentials
- Existing VPC with private subnets (and public subnets if enabling public access)
- Container image pushed to Amazon ECR

#### Deployment Steps

1. **Push your Docker image to ECR** (see "Pushing to Amazon ECR" section below)

2. **Navigate to the terraform directory**:

```bash
cd terraform
```

3. **Create a `terraform.tfvars` file** with your configuration:

```hcl
# Basic Configuration
app_name  = "simple-nodejs-server"
image_uri = "123456789012.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-server"
image_tag = "aws_transform_0f35a"
vpc_id    = "vpc-12345678"

# Network Configuration
private_subnet_ids = ["subnet-12345678", "subnet-87654321"]
public_subnet_ids  = ["subnet-public1", "subnet-public2"]
vpc_cidr          = "10.0.0.0/16"
route_table_ids   = ["rtb-xxxxxxxxxxxxx", "rtb-yyyyyyyyyyyyy"]

# Load Balancer Configuration
create_alb              = true
enable_alb_public_access = false

# Application Configuration
container_port    = 3000
desired_count     = 1
task_cpu         = 256
task_memory      = 512
health_check_path = "/"

# Logging Configuration
log_retention_days = 14
```

4. **Initialize Terraform**:

```bash
terraform init
```

5. **Review the deployment plan**:

```bash
terraform plan
```

6. **Apply the configuration**:

```bash
terraform apply
```

7. **Get the Load Balancer DNS** (if ALB was created):

```bash
terraform output load_balancer_dns
```

#### Cleanup

To destroy the Terraform-managed infrastructure:

```bash
terraform destroy
```

### Pushing to Amazon ECR

Before deploying to ECS, you need to push your Docker image to Amazon ECR:

1. **Create an ECR repository** (if not already created):

```bash
aws ecr create-repository \
  --repository-name simple-nodejs-server \
  --region us-east-1
```

2. **Authenticate Docker to ECR**:

```bash
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin 123456789012.dkr.ecr.us-east-1.amazonaws.com
```

3. **Tag your Docker image**:

```bash
docker tag simple-nodejs-server:latest 123456789012.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-server:aws_transform_0f35a
```

4. **Push the image to ECR**:

```bash
docker push 123456789012.dkr.ecr.us-east-1.amazonaws.com/simple-nodejs-server:aws_transform_0f35a
```

## Additional Notes

- The application has no external dependencies beyond Node.js built-in modules
- No package.json file is required
- The container is optimized for minimal size and security
- The ECS deployment templates use a secure-by-default architecture with VPC endpoints and least-privilege security groups
- For production deployments, consider enabling the Application Load Balancer for better availability and health checking
