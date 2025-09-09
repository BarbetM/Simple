User: Create a code readme file with the following details: 
    This is a simple Node.js application that creates an HTTP server.
    The server listens on port 3000 and responds with "Hello World!" to all requests.
    There is no package.json file, which means there are no explicit dependencies beyond the built-in Node.js modules.
    The application uses the built-in 'http' module from Node.js.
    The server is currently configured to listen only on localhost (127.0.0.1).

Model: # Simple Node.js HTTP Server

A basic HTTP server implementation using Node.js built-in modules that responds with "Hello World!" to all incoming requests.

## Description

This is a minimal Node.js application that demonstrates how to create a simple HTTP server using only Node.js built-in modules. The server responds with a "Hello World!" message to any HTTP request it receives.

## Features

- ✅ Simple HTTP server implementation
- ✅ No external dependencies required
- ✅ Uses Node.js built-in `http` module
- ✅ Responds to all HTTP methods (GET, POST, etc.)
- ✅ Lightweight and fast

## Prerequisites

- Node.js (version 12.0 or higher recommended)

## Installation

No installation of dependencies is required since this application uses only Node.js built-in modules.

1. Clone or download the application files
2. Navigate to the project directory

## Usage

### Starting the Server

```bash
node server.js
```

### Accessing the Server

Once the server is running, you can access it by:

- Opening your web browser and navigating to: `http://localhost:3000`
- Using curl: `curl http://localhost:3000`
- Using any HTTP client to make requests to `http://127.0.0.1:3000`

The server will respond with:
```
Hello World!
```

### Stopping the Server

To stop the server, press `Ctrl + C` in the terminal where the server is running.

## Configuration

### Port Configuration
- **Default Port**: 3000
- **Host**: localhost (127.0.0.1)

To modify the port or host, edit the server configuration in the source code.

## Technical Details

- **Runtime**: Node.js
- **Dependencies**: None (uses built-in modules only)
- **Module Used**: `http` (Node.js built-in module)
- **Network**: Listens only on localhost interface
- **Response**: Plain text "Hello World!" message

## File Structure

```
project-directory/
├── server.js          # Main server file
└── README.md          # This file
```

## Limitations

- Server only listens on localhost (not accessible from external networks)
- No routing - all requests receive the same response
- No error handling for different HTTP methods
- No logging or request monitoring
- No package.json file present

## Troubleshooting

### Common Issues

1. **Port already in use**
   - Error: `EADDRINUSE: address already in use :::3000`
   - Solution: Stop any other processes using port 3000 or modify the port number

2. **Permission denied**
   - Error: `EACCES: permission denied`
   - Solution: Ensure you have proper permissions to bind to the specified port

3. **Node.js not found**
   - Error: `node: command not found`
   - Solution: Install Node.js or ensure it's properly added to your PATH

## License

This project is provided as-is for educational and demonstration purposes.
