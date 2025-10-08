const http = require('http');

// Use environment variables with fallback defaults
const hostname = process.env.HOST || '0.0.0.0'; // Changed from 127.0.0.1 to work in containers
const port = process.env.PORT || 3000;

const server = http.createServer((req, res) => {
  // Set the response HTTP header with a 200 OK status and plain text content type
  res.writeHead(200, { 'Content-Type': 'text/plain' });
  // Send the response body "Hello World"
  res.end('Hello World!\n');
});

server.listen(port, hostname, () => {
  console.log(`Server running at http://${hostname}:${port}/`);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('SIGTERM received, shutting down gracefully');
  server.close(() => {
    console.log('Process terminated');
  });
});

process.on('SIGINT', () => {
  console.log('SIGINT received, shutting down gracefully');
  server.close(() => {
    console.log('Process terminated');
  });
});