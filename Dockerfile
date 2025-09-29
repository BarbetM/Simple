# Use Amazon Linux 2023 as base image
FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js 20
RUN dnf update -y && \
    dnf install -y nodejs npm && \
    dnf clean all

# Create appuser for security
RUN dnf install -y shadow-utils && \
    groupadd -r appuser && useradd -r -g appuser appuser

# Set working directory
WORKDIR /app

# Copy application files with proper ownership
COPY --chown=appuser:appuser index.js ./

# Create a modified version of index.js that binds to 0.0.0.0 instead of 127.0.0.1
RUN sed -i "s/127.0.0.1/0.0.0.0/g" index.js

# Switch to non-root user
USER appuser

# Expose port 3000
EXPOSE 3000

# Start the application
CMD ["node", "index.js"]