# Docker Instructions for Simple Node.js Server

This document provides instructions for building, running, and deploying the containerized Simple Node.js HTTP Server application.

## Prerequisites

- Docker or Finch installed on your system
- AWS CLI configured (for ECR deployment)
- Access to AWS Elastic Container Registry (ECR)

## Building the Docker Image

### Using Docker

```bash
docker build -t simple-nodejs-server:latest .
```

### Using Finch

```bash
finch build -t simple-nodejs-server:latest .
```

## Running the Container Locally

### Using Docker

```bash
# Run the container
docker run -d -p 3000:3000 --name simple-server simple-nodejs-server:latest

# View logs
docker logs simple-server

# Stop the container
docker stop simple-server

# Remove the container
docker rm simple-server
```

### Using Finch

```bash
# Run the container
finch run -d -p 3000:3000 --name simple-server simple-nodejs-server:latest

# View logs
finch logs simple-server

# Stop the container
finch stop simple-server

# Remove the container
finch rm simple-server
```

## Testing the Application

Once the container is running, you can test it using:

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

## Container Details

- **Base Image**: Amazon Linux 2023
- **Node.js Version**: 18.20.8
- **Application Port**: 3000
- **User**: appuser (non-root)
- **Working Directory**: /app
- **Health Check**: Enabled (checks every 30 seconds)

## Health Check

The container includes a built-in health check that verifies the application is responding correctly:

```bash
# Check container health status
docker inspect --format='{{.State.Health.Status}}' simple-server
```

Possible statuses:
- `starting` - Health check is initializing
- `healthy` - Application is responding correctly
- `unhealthy` - Application is not responding

## Troubleshooting

### Container won't start

```bash
# Check container logs
docker logs simple-server

# Check if port 3000 is already in use
lsof -i :3000  # On Linux/Mac
netstat -ano | findstr :3000  # On Windows
```

### Application not accessible

1. Verify the container is running:
   ```bash
   docker ps
   ```

2. Check port mapping:
   ```bash
   docker port simple-server
   ```

3. Verify network connectivity:
   ```bash
   docker exec simple-server curl http://localhost:3000
   ```

### View container resource usage

```bash
docker stats simple-server
```

## Deploying to AWS ECS

### Prerequisites

- AWS CLI configured with appropriate credentials
- ECR repository created (or will be created automatically)
- VPC with at least 2 subnets in different availability zones
- AWS account ID and region information

### Step 1: Tag and Push Image to ECR

```bash
# Set your AWS account ID and region
export AWS_ACCOUNT_ID=<your-account-id>
export AWS_REGION=us-east-1

# Authenticate Docker to ECR
aws ecr get-login-password --region $AWS_REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Tag the image
docker tag simple-nodejs-server:latest $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/test:aws_transform_00059

# Push to ECR
docker push $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/test:aws_transform_00059
```

### Step 2: Deploy with CloudFormation

The CloudFormation template creates a complete ECS infrastructure including:
- ECS Cluster
- ECS Task Definition
- ECS Service with Auto Scaling
- Application Load Balancer (ALB)
- Security Groups
- IAM Roles and Policies
- CloudWatch Log Groups

#### Deploy the CloudFormation Stack

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-server-ecs-infrastructure.json \
  --stack-name simple-nodejs-server-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
    ImageUri=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/test \
    ImageTag=aws_transform_00059 \
    VpcId=vpc-xxxxxxxxx \
    SubnetIds=subnet-xxxxxxxx,subnet-yyyyyyyy \
    TaskCpu=512 \
    TaskMemory=1024
```

#### How to Select Parameters

1. **ImageUri**: Your ECR repository URI (without the tag)
   ```bash
   # Format: <account-id>.dkr.ecr.<region>.amazonaws.com/<repository-name>
   # Example: 123456789012.dkr.ecr.us-east-1.amazonaws.com/test
   ```

2. **ImageTag**: The tag of your Docker image
   ```bash
   # Use: aws_transform_00059
   ```

3. **VpcId**: Your VPC ID where the ECS service will run
   ```bash
   # Find your VPC ID
   aws ec2 describe-vpcs --query 'Vpcs[*].[VpcId,Tags[?Key==`Name`].Value|[0]]' --output table
   ```

4. **SubnetIds**: Comma-separated list of at least 2 subnet IDs in different availability zones
   ```bash
   # Find your subnets
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=<your-vpc-id>" \
     --query 'Subnets[*].[SubnetId,AvailabilityZone,CidrBlock]' --output table
   
   # Example: subnet-abc123,subnet-def456
   ```

5. **TaskCpu**: CPU units for the ECS task (Recommended: 512)
   - 256 (.25 vCPU) - Minimal
   - 512 (.5 vCPU) - **Recommended for this application**
   - 1024 (1 vCPU) - For higher load
   - 2048 (2 vCPU) - For production workloads

6. **TaskMemory**: Memory in MB for the ECS task (Recommended: 1024)
   - 512 MB - Minimal
   - 1024 MB - **Recommended for this application**
   - 2048 MB - For higher memory requirements

#### Monitor Deployment

```bash
# Check stack status
aws cloudformation describe-stacks --stack-name simple-nodejs-server-ecs \
  --query 'Stacks[0].StackStatus' --output text

# Get stack outputs (including ALB URL)
aws cloudformation describe-stacks --stack-name simple-nodejs-server-ecs \
  --query 'Stacks[0].Outputs' --output table
```

#### Access Your Application

Once deployed, get the Application Load Balancer URL:

```bash
# Get the ALB URL from CloudFormation outputs
aws cloudformation describe-stacks --stack-name simple-nodejs-server-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerUrl`].OutputValue' --output text
```

Then access your application:
```bash
curl http://<alb-url>
```

### Step 3: Deploy with Terraform (Alternative)

Terraform templates have also been generated in the `terraform/` directory.

#### Initialize and Deploy

```bash
cd terraform

# Initialize Terraform
terraform init

# Review the deployment plan
terraform plan \
  -var="image_uri=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/test" \
  -var="image_tag=aws_transform_00059" \
  -var="vpc_id=vpc-xxxxxxxxx" \
  -var="subnet_ids=[\"subnet-xxxxxxxx\",\"subnet-yyyyyyyy\"]"

# Apply the configuration
terraform apply \
  -var="image_uri=$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/test" \
  -var="image_tag=aws_transform_00059" \
  -var="vpc_id=vpc-xxxxxxxxx" \
  -var="subnet_ids=[\"subnet-xxxxxxxx\",\"subnet-yyyyyyyy\"]"
```

#### Get Outputs

```bash
# Get the ALB URL
terraform output load_balancer_url
```

### Cleanup

#### CloudFormation

```bash
# Delete the stack
aws cloudformation delete-stack --stack-name simple-nodejs-server-ecs

# Wait for deletion to complete
aws cloudformation wait stack-delete-complete --stack-name simple-nodejs-server-ecs
```

#### Terraform

```bash
cd terraform
terraform destroy
```

## Image Optimization

The Dockerfile includes several optimizations:

1. **Layer Caching**: Dependencies are installed in separate layers for faster rebuilds
2. **Security**: Runs as non-root user (appuser)
3. **Size Optimization**: DNF cache is cleaned after package installation
4. **.dockerignore**: Excludes unnecessary files from build context
5. **Health Check**: Monitors application availability

## Environment Variables

This application currently does not use environment variables. If you need to customize the port or other settings, you can pass environment variables:

```bash
docker run -d -p 8080:8080 -e PORT=8080 --name simple-server simple-nodejs-server:latest
```

Note: You would need to modify `index.js` to read from environment variables.

## Security Considerations

- ✅ Runs as non-root user (appuser)
- ✅ Uses specific base image version (Amazon Linux 2023)
- ✅ Minimal attack surface (only necessary packages installed)
- ✅ No secrets or credentials in the image
- ⚠️ Consider implementing HTTPS for production use
- ⚠️ Add rate limiting for production deployments

## Additional Resources

- [Docker Documentation](https://docs.docker.com/)
- [Finch Documentation](https://github.com/runfinch/finch)
- [Amazon ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [Amazon ECR Documentation](https://docs.aws.amazon.com/ecr/)
