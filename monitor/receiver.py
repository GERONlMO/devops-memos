from datetime import datetime,timezone
from http.server import BaseHTTPRequestHandler,HTTPServer
import json
class Receiver(BaseHTTPRequestHandler):
 def do_POST(self):
  data=json.loads(self.rfile.read(int(self.headers['Content-Length'])))
  for item in data['alerts']:
   print(datetime.now(timezone.utc).isoformat(), item['labels']['alertname'],item['status'],flush=True)
  self.send_response(200)
  self.end_headers()
HTTPServer(('127.0.0.1',19195),Receiver).serve_forever()
