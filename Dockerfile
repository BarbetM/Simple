FROM public.ecr.aws/amazonlinux/amazonlinux:2

# Install Node.js from NodeSource repository
RUN yum update -y && \
    yum install -y curl && \
    curl -sL https://rpm.nodesource.com/setup_16.x | bash - && \
    yum install -y nodejs && \
    yum clean all && \
    rm -rf /var/cache/yum

# Create app directory
WORKDIR /app

# Copy package.json and package-lock.json (if available)
COPY package.json ./

# Copy application code
COPY index.js ./

# Expose the application port
EXPOSE 3000

# Set the command to run the application
CMD ["npm", "start"]