# Use Amazon Linux 2023 as base image
FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js 20
RUN dnf update -y && \
    dnf install -y nodejs npm && \
    dnf clean all

# Create a non-root user for security
RUN dnf install -y shadow-utils && \
    groupadd -r appuser && useradd -r -g appuser appuser

# Set working directory
WORKDIR /app

# Copy application files with proper ownership
COPY --chown=appuser:appuser index.js .
COPY --chown=appuser:appuser readme.md .

# Switch to non-root user
USER appuser

# Expose port 3000
EXPOSE 3000

# Health check using Node.js built-in modules
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD node -e "const http = require('http'); const req = http.request({hostname: 'localhost', port: 3000, path: '/', timeout: 2000}, (res) => { process.exit(res.statusCode === 200 ? 0 : 1); }); req.on('error', () => process.exit(1)); req.end();"

# Start the application
CMD ["node", "index.js"]