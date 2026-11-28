#!/usr/bin/env python3
"""
FastPay Interactive App Server
Serves the FastPay app locally and automatically opens it in your default web browser.
"""

import http.server
import socketserver
import webbrowser
import os
import sys

PORT = 8080
DIRECTORY = os.path.join(os.path.dirname(os.path.abspath(__file__)), "web")

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)

def main():
    os.chdir(DIRECTORY)
    server_address = ("", PORT)
    
    # Allow port reuse
    socketserver.TCPServer.allow_reuse_address = True
    
    try:
        with socketserver.TCPServer(server_address, Handler) as httpd:
            url = f"http://localhost:{PORT}"
            print("=" * 60)
            print("  🚀 FastPay App is running!")
            print(f"  👉 Open URL: {url}")
            print("  Press Ctrl+C to stop the server.")
            print("=" * 60)
            
            # Open browser automatically
            try:
                webbrowser.open(url)
            except Exception:
                pass
                
            httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nFastPay server stopped.")
    except Exception as e:
        print(f"Error starting server: {e}")

if __name__ == "__main__":
    main()
