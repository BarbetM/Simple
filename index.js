const http = require('http');
const hostname = '0.0.0.0'; // Changed from 127.0.0.1 to accept connections from outside container
const port = process.env.PORT || 3000; // Allow port to be configured via environment variable
const server = http.createServer((req, res) => {
  // Set the response HTTP header with a 200 OK status and plain text content type
  res.writeHead(200, { 'Content-Type': 'text/plain' });
  // Send the response body "Hello World"
  res.end('Hello World!\n');
});
server.listen(port, hostname, () => {
  console.log(`Server running at http://${hostname}:${port}/`);
});