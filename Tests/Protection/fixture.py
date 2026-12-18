from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import sys

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        script = self.path.endswith('.js')
        if script:
            body = 'window.adLoaded=true' if '/ads/' in self.path else 'window.normalLoaded=true'
        else:
            body = f'''<!doctype html><div class="ad-banner">Ad</div><main>Article</main>
            <script src="http://127.0.0.1:{self.server.server_port}/ads/ad.js"></script>
            <script src="http://127.0.0.1:{self.server.server_port}/normal.js"></script>'''
        self.send_response(200)
        self.send_header('Content-Type','application/javascript' if script else 'text/html')
        self.send_header('Cache-Control','no-store')
        self.end_headers()
        self.wfile.write(body.encode())

server = ThreadingHTTPServer(('127.0.0.1',0), Handler)
Path(sys.argv[1]).write_text(str(server.server_port))
server.serve_forever()
