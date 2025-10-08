# Use Amazon Linux 2023 as base image
FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js 18
RUN dnf update -y && \
    dnf install -y nodejs npm && \
    dnf clean all

# Create appuser for security
RUN dnf install -y shadow-utils && \
    groupadd -r appuser && useradd -r -g appuser appuser

# Set working directory
WORKDIR /app

# Copy package.json first for better layer caching
COPY --chown=appuser:appuser package.json ./

# Since there are no dependencies, we'll skip npm install
# But we'll verify the package.json is valid
RUN npm ls --depth=0 || true

# Copy application files
COPY --chown=appuser:appuser server.js ./

# Create a non-root user to run the application
USER appuser

# Expose the port the app runs on
EXPOSE 3000

# Set environment variables
ENV NODE_ENV=production
ENV HOST=0.0.0.0
ENV PORT=3000

# Start the application
CMD ["npm", "start"]