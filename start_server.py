#!/usr/bin/env python3
"""
Simple HTTP Server for PDF Scanner App Demo
This will serve the demo page on http://localhost:8080
"""

import http.server
import socketserver
import os
import sys
import webbrowser
from pathlib import Path

# Fix Windows console encoding
if sys.platform == 'win32':
    sys.stdout.reconfigure(encoding='utf-8')
    sys.stderr.reconfigure(encoding='utf-8')

# Configuration
PORT = 8080
DIRECTORY = "web"

class CustomHTTPRequestHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)
    
    def end_headers(self):
        # Add CORS headers for local development
        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type')
        super().end_headers()
    
    def do_GET(self):
        # Redirect root to demo.html
        if self.path == '/':
            self.path = '/demo.html'
        return super().do_GET()

def main():
    # Get the script directory
    script_dir = Path(__file__).parent
    web_dir = script_dir / DIRECTORY
    
    # Check if web directory exists
    if not web_dir.exists():
        print(f"❌ Error: '{DIRECTORY}' directory not found!")
        print(f"Expected location: {web_dir}")
        sys.exit(1)
    
    # Change to script directory
    os.chdir(script_dir)
    
    # Create server
    Handler = CustomHTTPRequestHandler
    
    try:
        with socketserver.TCPServer(("", PORT), Handler) as httpd:
            print("=" * 60)
            print("  PDF Scanner App - Local Demo Server")
            print("=" * 60)
            print()
            print(f"✅ Server started successfully!")
            print()
            print(f"🌐 Server running at: http://localhost:{PORT}")
            print(f"📁 Serving directory: {web_dir}")
            print()
            print("=" * 60)
            print()
            print("⚠️  NOTE: This is a demo page only!")
            print("   To run the full Flutter app, you need to:")
            print("   1. Install Flutter from https://flutter.dev")
            print("   2. Run: flutter pub get")
            print("   3. Run: flutter run -d web-server")
            print()
            print("=" * 60)
            print()
            print("Press Ctrl+C to stop the server")
            print()
            
            # Try to open browser automatically
            try:
                webbrowser.open(f'http://localhost:{PORT}')
                print("🌐 Opening browser...")
            except:
                print("💡 Please open your browser and go to:")
                print(f"   http://localhost:{PORT}")
            
            print()
            print("Server is running... waiting for requests")
            print()
            
            # Serve forever
            httpd.serve_forever()
            
    except KeyboardInterrupt:
        print("\n")
        print("=" * 60)
        print("Server stopped by user")
        print("=" * 60)
        sys.exit(0)
    except OSError as e:
        if "Address already in use" in str(e):
            print(f"❌ Error: Port {PORT} is already in use!")
            print(f"   Try closing other applications or use a different port.")
            print(f"   You can modify the PORT variable in this script.")
        else:
            print(f"❌ Error: {e}")
        sys.exit(1)
    except Exception as e:
        print(f"❌ Unexpected error: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()
