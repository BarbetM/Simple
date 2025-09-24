FROM public.ecr.aws/amazonlinux/amazonlinux:2023

# Update system and install Node.js and shadow-utils for useradd
RUN dnf update -y && \
    dnf install -y nodejs npm shadow-utils && \
    dnf clean all

# Create app directory
WORKDIR /app

# Copy application files
COPY index.js .

# Create a non-root user and switch to it
RUN useradd -r -u 1001 -g 0 appuser
USER 1001

# Expose the port the app runs on
EXPOSE 3000

# Command to run the application
CMD ["node", "index.js"]