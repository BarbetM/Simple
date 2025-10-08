# Docker Instructions for Simple Node.js Server

This document provides instructions for building and running the containerized Simple Node.js HTTP Server application.

## Prerequisites

- Docker or Finch installed on your system
- Access to the application source code

## Building the Docker Image

To build the Docker image, run the following command from the project root directory:

```bash
docker build -t simple-node-server .
```

Or using Finch:

```bash
finch build -t simple-node-server .
```

## Running the Container

### Basic Run Command

To run the container with default settings:

```bash
docker run -p 3000:3000 simple-node-server
```

Or using Finch:

```bash
finch run -p 3000:3000 simple-node-server
```

### Run in Background (Detached Mode)

To run the container in the background:

```bash
docker run -d -p 3000:3000 --name simple-server simple-node-server
```

### Custom Port Configuration

To run the application on a different port (e.g., port 8080):

```bash
docker run -p 8080:3000 -e PORT=3000 simple-node-server
```

Note: The container internally uses port 3000, but you can map it to any external port.

## Accessing the Application

Once the container is running, you can access the application:

- **Web Browser**: Navigate to `http://localhost:3000`
- **cURL**: `curl http://localhost:3000`
- **Expected Response**: `Hello World!`

## Container Management

### View Running Containers

```bash
docker ps
```

### View Container Logs

```bash
docker logs simple-server
```

### Stop the Container

```bash
docker stop simple-server
```

### Remove the Container

```bash
docker rm simple-server
```

## Environment Variables

The application supports the following environment variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `PORT` | `3000` | Port number for the HTTP server |
| `HOST` | `0.0.0.0` | Host address (should remain 0.0.0.0 for containers) |
| `NODE_ENV` | `production` | Node.js environment |

### Example with Environment Variables

```bash
docker run -p 8080:8080 -e PORT=8080 -e NODE_ENV=development simple-node-server
```

## Image Details

- **Base Image**: Amazon Linux 2023
- **Node.js Version**: 18.x
- **Application User**: appuser (non-root)
- **Working Directory**: /app
- **Exposed Port**: 3000

## Security Features

- Runs as non-root user (`appuser`)
- Minimal base image (Amazon Linux 2023)
- No unnecessary packages installed
- Production-optimized Node.js environment

## Troubleshooting

### Container Won't Start

1. Check if port 3000 is already in use:
   ```bash
   netstat -tulpn | grep :3000
   ```

2. View container logs for errors:
   ```bash
   docker logs <container-name>
   ```

### Cannot Access Application

1. Ensure port mapping is correct (`-p 3000:3000`)
2. Check if the container is running: `docker ps`
3. Verify firewall settings allow traffic on the mapped port

### Permission Issues

The application runs as a non-root user (`appuser`) for security. If you encounter permission issues, ensure your Docker daemon is properly configured.

## Development vs Production

This Dockerfile is optimized for production use with:
- Non-root user execution
- Minimal attack surface
- Production Node.js environment
- Optimized layer caching

For development, you might want to:
- Mount source code as volumes
- Use development Node.js environment
- Enable additional debugging tools

## Next Steps

After successfully running the container locally, you can:
1. Push the image to a container registry (ECR, Docker Hub, etc.)
2. Deploy to container orchestration platforms (ECS, EKS, etc.)
3. Set up CI/CD pipelines for automated builds and deployments
## AWS ECS Deployment

This section provides instructions for deploying the containerized application to Amazon ECS using the generated CloudFormation and Terraform templates.

### CloudFormation Deployment

#### Prerequisites
- AWS CLI configured with appropriate permissions
- Docker image pushed to Amazon ECR
- VPC and subnets available for deployment

#### Deploy with CloudFormation

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-node-server-ecs-infrastructure.json \
  --stack-name simple-node-server-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
  ImageUri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test \
  ImageTag=aws_transform_adee0 \
  VpcId=vpc-12345678 \
  SubnetIds=subnet-123,subnet-456 \
  TaskCpu=512 \
  TaskMemory=1024
```

#### Parameter Selection Guide

**Required Parameters:**
- `ImageUri`: Your ECR repository URI (format: `account-id.dkr.ecr.region.amazonaws.com/repository-name`)
- `ImageTag`: Docker image tag (e.g., `latest`, `v1.0.0`, or `aws_transform_adee0`)
- `VpcId`: VPC ID where ECS service will run (format: `vpc-xxxxxxxxx`)
- `SubnetIds`: Comma-separated list of subnet IDs (format: `subnet-xxx,subnet-yyy`)

**Optional Parameters:**
- `TaskCpu`: CPU units for the task (recommended: `512` for this lightweight app)
- `TaskMemory`: Memory in MB for the task (recommended: `1024` for this lightweight app)

**How to find these values:**

1. **VPC ID**: 
   ```bash
   aws ec2 describe-vpcs --query 'Vpcs[0].VpcId' --output text
   ```

2. **Subnet IDs**:
   ```bash
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=YOUR_VPC_ID" --query 'Subnets[*].SubnetId' --output text
   ```

3. **ECR Repository URI**:
   ```bash
   aws ecr describe-repositories --repository-names test --query 'repositories[0].repositoryUri' --output text
   ```

#### Optimal Resource Configuration

For this simple Node.js application, the recommended resource allocation is:

- **TaskCpu**: `512` (0.5 vCPU) - Sufficient for lightweight HTTP server
- **TaskMemory**: `1024` (1 GB) - Adequate for Node.js runtime and application

These values provide good performance while keeping costs low. You can adjust based on your specific requirements:

- **Light load**: CPU: 256, Memory: 512
- **Medium load**: CPU: 512, Memory: 1024 (recommended)
- **Heavy load**: CPU: 1024, Memory: 2048

### Terraform Deployment

#### Prerequisites
- Terraform installed (version 0.12+)
- AWS CLI configured with appropriate permissions
- Docker image pushed to Amazon ECR

#### Deploy with Terraform

1. **Navigate to Terraform directory**:
   ```bash
   cd terraform
   ```

2. **Initialize Terraform**:
   ```bash
   terraform init
   ```

3. **Review the deployment plan**:
   ```bash
   terraform plan \
     -var="image_uri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test" \
     -var="image_tag=aws_transform_adee0" \
     -var="vpc_id=vpc-12345678" \
     -var="subnet_ids=[\"subnet-123\",\"subnet-456\"]"
   ```

4. **Apply the configuration**:
   ```bash
   terraform apply \
     -var="image_uri=434648646987.dkr.ecr.us-east-1.amazonaws.com/test" \
     -var="image_tag=aws_transform_adee0" \
     -var="vpc_id=vpc-12345678" \
     -var="subnet_ids=[\"subnet-123\",\"subnet-456\"]"
   ```

#### Terraform Variables

Create a `terraform.tfvars` file for easier management:

```hcl
image_uri = "434648646987.dkr.ecr.us-east-1.amazonaws.com/test"
image_tag = "aws_transform_adee0"
vpc_id = "vpc-12345678"
subnet_ids = ["subnet-123", "subnet-456"]
task_cpu = 512
task_memory = 1024
```

Then deploy with:
```bash
terraform apply
```

### Post-Deployment

After successful deployment, your application will be available through:

1. **Application Load Balancer**: The CloudFormation/Terraform templates create an ALB that distributes traffic to your ECS tasks
2. **ECS Service**: Manages the desired number of running tasks
3. **Auto Scaling**: Automatically adjusts the number of tasks based on demand

#### Accessing Your Deployed Application

1. **Get the Load Balancer DNS name**:
   ```bash
   aws elbv2 describe-load-balancers --query 'LoadBalancers[?contains(LoadBalancerName, `simple-node-server`)].DNSName' --output text
   ```

2. **Test the application**:
   ```bash
   curl http://YOUR_ALB_DNS_NAME/
   ```

#### Monitoring and Logs

- **CloudWatch Logs**: Application logs are automatically sent to CloudWatch
- **ECS Console**: Monitor task health and performance in the AWS ECS console
- **CloudWatch Metrics**: View CPU, memory, and network metrics

### Cleanup

#### CloudFormation Cleanup
```bash
aws cloudformation delete-stack --stack-name simple-node-server-ecs
```

#### Terraform Cleanup
```bash
cd terraform
terraform destroy
```

### Cost Optimization

For production deployments, consider:

1. **Fargate Spot**: Use Fargate Spot for cost savings (up to 70% reduction)
2. **Right-sizing**: Monitor actual resource usage and adjust CPU/memory accordingly
3. **Auto Scaling**: Configure auto scaling to handle traffic spikes efficiently
4. **Reserved Capacity**: For predictable workloads, consider ECS capacity providers

### Security Best Practices

The generated templates include:

- ✅ **VPC Security**: Tasks run in private subnets with security groups
- ✅ **IAM Roles**: Least privilege access for ECS tasks and services
- ✅ **Container Security**: Non-root user execution
- ✅ **Network Security**: Application Load Balancer with security groups
- ✅ **Logging**: CloudWatch integration for monitoring and debugging