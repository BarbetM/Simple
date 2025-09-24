FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js 20
RUN dnf update -y && \
    dnf install -y nodejs npm && \
    dnf clean all

# Create app directory
WORKDIR /app

# Copy application code
COPY index.js .

# Modify the application to listen on all interfaces instead of just localhost
RUN sed -i 's/127.0.0.1/0.0.0.0/g' index.js

# Expose the port the app runs on
EXPOSE 3000

# Command to run the application
CMD ["node", "index.js"]