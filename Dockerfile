FROM public.ecr.aws/amazonlinux/amazonlinux:2

# Install dependencies
RUN yum update -y && \
    yum install -y curl && \
    curl -sL https://rpm.nodesource.com/setup_16.x | bash - && \
    yum install -y nodejs && \
    yum clean all

# Create app directory
WORKDIR /usr/src/app

# Copy application code
COPY index.js .

# Expose the application port
EXPOSE 3000

# Change the host from localhost to 0.0.0.0 to allow external connections
ENV HOST=0.0.0.0
ENV PORT=3000

# Start the application
CMD ["node", "index.js"]