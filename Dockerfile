FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js 20
RUN dnf update -y && \
    dnf install -y nodejs npm shadow-utils && \
    dnf clean all

# Verify Node.js installation
RUN node --version && npm --version

# Create non-root user
RUN groupadd -r appuser && useradd -r -g appuser appuser

# Set working directory
WORKDIR /app

# Copy application files
COPY --chown=appuser:appuser index.js .

# Expose the application port
EXPOSE 3000

# Switch to non-root user
USER appuser

# Start the application
# We need to modify the hostname to 0.0.0.0 to accept connections from outside the container
CMD ["node", "-e", "const http = require('http'); const hostname = '0.0.0.0'; const port = 3000; const server = http.createServer((req, res) => { res.writeHead(200, { 'Content-Type': 'text/plain' }); res.end('Hello World!\\n'); }); server.listen(port, hostname, () => { console.log(`Server running at http://${hostname}:${port}/`); });"]
