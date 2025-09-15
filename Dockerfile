FROM public.ecr.aws/amazonlinux/amazonlinux:2

# Install Node.js
RUN yum update -y && \
    yum install -y tar gzip curl && \
    curl -sL https://rpm.nodesource.com/setup_16.x | bash - && \
    yum install -y nodejs && \
    yum clean all

# Create app directory
WORKDIR /app

# Copy application files
COPY index.js .

# Expose the port the app runs on
EXPOSE 3000

# Change the hostname from localhost to 0.0.0.0 to allow external connections
ENV HOST=0.0.0.0

# Command to run the application
CMD ["node", "index.js"]