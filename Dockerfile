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
COPY --chown=appuser:appuser readme.md ./

# Create a simple package.json for better Node.js practices
RUN echo '{"name": "simple-node-server", "version": "1.0.0", "description": "Simple Node.js HTTP server", "main": "index.js", "scripts": {"start": "node index.js"}, "engines": {"node": ">=18.0.0"}}' > package.json && \
    chown appuser:appuser package.json

# Switch to non-root user
USER appuser

# Expose the port the app runs on
EXPOSE 3000

# Command to run the application
CMD ["node", "index.js"]