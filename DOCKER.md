# Docker Instructions for Simple Node.js Application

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
- Use the Dockerfile in the current directory
- Create an image tagged as `simple-nodejs-app`
- Install Node.js 18 on Amazon Linux 2023
- Set up a non-root user for security
- Copy the application files

## Running the Container

To run the container, use the following command:

```bash
docker run -d -p 3000:3000 --name simple-app simple-nodejs-app
```

### Command Explanation:
- `-d`: Run the container in detached mode (background)
- `-p 3000:3000`: Map port 3000 from the container to port 3000 on your host
- `--name simple-app`: Give the container a friendly name
- `simple-nodejs-app`: The image to run

## Accessing the Application

Once the container is running, you can access the application:

### Using a Web Browser:
Navigate to: `http://localhost:3000`

### Using curl:
```bash
curl http://localhost:3000
```

You should see the response:
```
Hello World!
```

## Managing the Container

### View Running Containers:
```bash
docker ps
```

### View Container Logs:
```bash
docker logs simple-app
```

### Stop the Container:
```bash
docker stop simple-app
```

### Start the Container Again:
```bash
docker start simple-app
```

### Remove the Container:
```bash
docker rm simple-app
```

## Image Details

- **Base Image**: public.ecr.aws/amazonlinux/amazonlinux:2023
- **Node.js Version**: 18.x
- **Application Port**: 3000
- **User**: appuser (non-root)
- **Working Directory**: /app

## Security Features

- Runs as a non-root user (`appuser`)
- Minimal base image (Amazon Linux 2023)
- Only necessary dependencies installed
- No unnecessary files included (via .dockerignore)

## Troubleshooting

### Port Already in Use
If you get an error that port 3000 is already in use, you can:

1. Stop the process using port 3000, or
2. Map to a different host port:
   ```bash
   docker run -d -p 8080:3000 --name simple-app simple-nodejs-app
   ```
   Then access the app at `http://localhost:8080`

### Container Won't Start
Check the logs for errors:
```bash
docker logs simple-app
```

### Rebuilding After Code Changes
If you modify the application code:
1. Stop and remove the existing container:
   ```bash
   docker stop simple-app
   docker rm simple-app
   ```
2. Rebuild the image:
   ```bash
   docker build -t simple-nodejs-app .
   ```
3. Run the new container:
   ```bash
   docker run -d -p 3000:3000 --name simple-app simple-nodejs-app
   ```

## Deployment to AWS ECS

### CloudFormation Deployment

The CloudFormation template has been generated at `cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json`.

#### Prerequisites for Deployment:
- AWS CLI installed and configured
- An ECR repository with your Docker image pushed
- A VPC with at least one subnet
- Appropriate IAM permissions to create ECS resources

#### Deployment Command:

```bash
# Deploy with parameter overrides
aws cloudformation deploy \
  --template-file cloudformation-templates/simple-nodejs-app-ecs-infrastructure.json \
  --stack-name simple-nodejs-app-ecs \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
    ImageUri=<YOUR_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/matt-simple \
    ImageTag=aws_transform_2962b \
    VpcId=<YOUR_VPC_ID> \
    SubnetIds=<SUBNET_ID_1>,<SUBNET_ID_2> \
    TaskCpu=256 \
    TaskMemory=512
```

#### Parameter Selection Guide:

1. **ImageUri**: Your ECR repository URI
   - Format: `<account-id>.dkr.ecr.<region>.amazonaws.com/<repository-name>`
   - Find it in AWS Console: ECR → Repositories → Select your repository → Copy URI

2. **ImageTag**: The tag of your Docker image (default: `aws_transform_2962b`)

3. **VpcId**: Your VPC ID
   - Find it in AWS Console: VPC → Your VPCs
   - Format: `vpc-xxxxxxxxx`

4. **SubnetIds**: Comma-separated list of subnet IDs
   - Find them in AWS Console: VPC → Subnets
   - Format: `subnet-xxxxx,subnet-yyyyy`
   - Recommendation: Use at least 2 subnets in different availability zones

5. **TaskCpu**: CPU units for the task (default: 256)
   - 256 (.25 vCPU) - Recommended for this lightweight application
   - 512 (.5 vCPU)
   - 1024 (1 vCPU)
   - 2048 (2 vCPU)

6. **TaskMemory**: Memory in MB (default: 512)
   - 512 MB - Recommended for this lightweight application
   - 1024 MB (1 GB)
   - 2048 MB (2 GB)

#### Verify Deployment:

```bash
# Check stack status
aws cloudformation describe-stacks --stack-name simple-nodejs-app-ecs

# Get the Application Load Balancer URL
aws cloudformation describe-stacks \
  --stack-name simple-nodejs-app-ecs \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerUrl`].OutputValue' \
  --output text
```

### Terraform Deployment

Terraform configuration files have been generated in the `terraform/` directory.

#### Prerequisites:
- Terraform installed (version 1.0 or higher)
- AWS CLI configured with appropriate credentials
- An ECR repository with your Docker image pushed

#### Deployment Steps:

1. Navigate to the terraform directory:
   ```bash
   cd terraform
   ```

2. Initialize Terraform:
   ```bash
   terraform init
   ```

3. Review the planned changes:
   ```bash
   terraform plan
   ```

4. Apply the configuration:
   ```bash
   terraform apply
   ```

5. When prompted, provide the required variables or create a `terraform.tfvars` file:
   ```hcl
   image_uri    = "<YOUR_ACCOUNT_ID>.dkr.ecr.<REGION>.amazonaws.com/matt-simple"
   image_tag    = "aws_transform_2962b"
   vpc_id       = "<YOUR_VPC_ID>"
   subnet_ids   = ["<SUBNET_ID_1>", "<SUBNET_ID_2>"]
   task_cpu     = "256"
   task_memory  = "512"
   ```

6. After successful deployment, get the Load Balancer URL:
   ```bash
   terraform output load_balancer_url
   ```

#### Clean Up:

To destroy the infrastructure:
```bash
terraform destroy
```

### Post-Deployment

Once deployed, your application will be accessible via the Application Load Balancer URL provided in the outputs. The infrastructure includes:

- ECS Cluster
- ECS Service with auto-scaling
- Application Load Balancer
- Security Groups
- IAM Roles and Policies
- CloudWatch Log Groups

The application will automatically scale based on CPU utilization and will be highly available across multiple availability zones.
