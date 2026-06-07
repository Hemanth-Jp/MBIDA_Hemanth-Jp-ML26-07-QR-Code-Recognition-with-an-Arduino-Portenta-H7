"""
@file urequests.py
@brief Minimal HTTP client library for MicroPython
@details Provides HTTP GET and POST functionality with SSL support.
         Lightweight implementation for resource-constrained devices.
"""

import usocket
import ujson

class Response:
    """
    @brief HTTP response handler
    @details Manages HTTP response parsing, status code extraction,
             and response body reading
    """
    
    def __init__(self, s):
        """
        @brief Initialize response object
        @param s Socket object containing HTTP response
        """
        self.socket = s
        self.encoding = "utf-8"
        self._cached = None  # Cached response body
        self.status_code = 0
        self.reason = ""
        self._read_status()

    def _read_status(self):
        """
        @brief Read and parse HTTP status line and headers
        @details Extracts status code and reason phrase, then skips headers
        """
        # Read status line (e.g., "HTTP/1.1 200 OK")
        line = self.socket.readline()
        line = line.split(None, 2)
        
        # Parse status code
        if len(line) < 2:
            self.status_code = 0
            return
        self.status_code = int(line[1])
        
        # Parse reason phrase if present
        if len(line) > 2:
            self.reason = line[2].rstrip()
        
        # Skip headers until blank line
        while True:
            line = self.socket.readline()
            if not line or line == b"\r\n":
                break

    @property
    def text(self):
        """
        @brief Get response body as text
        @details Reads and caches response body, converting to UTF-8 string
        @return Response body as string
        """
        if self._cached is None:
            # Read entire response and cache it
            self._cached = self.socket.read()
            self.socket.close()
        return str(self._cached, self.encoding)

    def close(self):
        """
        @brief Close the socket connection
        @details Releases socket resources
        """
        if self.socket:
            self.socket.close()
            self.socket = None

def request(method, url, data=None, json=None, headers=None):
    """
    @brief Send HTTP request
    @details Creates socket connection, wraps with SSL if HTTPS,
             sends HTTP request with headers and body
    @param method HTTP method (e.g., "GET", "POST")
    @param url Full URL including protocol (http:// or https://)
    @param data Optional raw request body data
    @param json Optional JSON data (will be serialized)
    @param headers Optional dictionary of HTTP headers
    @return Response object containing server response
    @raises ValueError If protocol is not http or https
    """
    # Parse URL into components
    try:
        proto, dummy, host, path = url.split("/", 3)
    except ValueError:
        proto, dummy, host = url.split("/", 2)
        path = ""
    
    # Determine port based on protocol
    if proto == "http:":
        port = 80
    elif proto == "https:":
        import ssl
        port = 443
    else:
        raise ValueError("Unsupported protocol: " + proto)

    # Parse port from host if specified
    if ":" in host:
        host, port = host.split(":", 1)
        port = int(port)

    # Resolve hostname to IP address
    ai = usocket.getaddrinfo(host, port, 0, usocket.SOCK_STREAM)
    ai = ai[0]

    # Create TCP socket
    s = usocket.socket(ai[0], ai[1], ai[2])
    
    try:
        # Connect to server
        s.connect(ai[-1])
        
        # Wrap with SSL if HTTPS
        if proto == "https:":
            s = ssl.wrap_socket(s, server_hostname=host)
        
        # Prepare request body
        if json is not None:
            # Serialize JSON data
            data = ujson.dumps(json)
            content_type = "application/json"
        else:
            content_type = "application/x-www-form-urlencoded"
        
        # Build HTTP request line
        s.write(b"%s /%s HTTP/1.0\r\n" % (method, path))
        s.write(b"Host: %s\r\n" % host)
        
        # Write custom headers
        if headers:
            for k, v in headers.items():
                s.write(k.encode())
                s.write(b": ")
                s.write(v.encode())
                s.write(b"\r\n")
        
        # Write Content-Type and Content-Length if body present
        if data:
            s.write(b"Content-Type: %s\r\n" % content_type)
            s.write(b"Content-Length: %d\r\n" % len(data))
        
        # End of headers
        s.write(b"\r\n")
        
        # Write request body if present
        if data:
            s.write(data.encode() if isinstance(data, str) else data)

        # Return Response object with socket
        return Response(s)
    except Exception as e:
        # Clean up socket on error
        s.close()
        raise e

def post(url, **kw):
    """
    @brief Send HTTP POST request
    @param url URL to send request to
    @param kw Keyword arguments passed to request()
    @return Response object
    """
    return request("POST", url, **kw)

def get(url, **kw):
    """
    @brief Send HTTP GET request
    @param url URL to send request to
    @param kw Keyword arguments passed to request()
    @return Response object
    """
    return request("GET", url, **kw)
