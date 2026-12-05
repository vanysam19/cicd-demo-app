import json
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs

from src.calculator import add


def handle_request(path):
    url = urlparse(path)
    if url.path == "/health":
        return 200, {"status": "ok"}
    if url.path == "/add":
        q = parse_qs(url.query)
        try:
            return 200, {"result": add(float(q["a"][0]), float(q["b"][0]))}
        except (KeyError, ValueError):
            return 400, {"error": "invalid numbers"}
    return 404, {"error": "not found"}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        status, body = handle_request(self.path)
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(body).encode())


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
