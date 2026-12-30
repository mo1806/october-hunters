#!/usr/bin/env python3
# Serves a pretended whole version in several bad moods. dev/whole_test.py PORT
import hashlib, http.server, json, os, subprocess, sys, tempfile
port = int(sys.argv[1]); d = tempfile.mkdtemp(); apk = os.path.join(d, 'Trial.apk'); open(apk, 'wb').write(os.urandom(9_000_000)); body = open(apk, 'rb').read()
lst = os.path.join(d, 'l.json'); json.dump({'base': '0.6', 'n': 0, 'packs': []}, open(lst, 'w'))
subprocess.check_call([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cloud/chain.py'), 'whole', lst, '0.6', '1', apk, f'http://127.0.0.1:{port}/Trial.apk', '1']); listing = open(lst, 'rb').read()
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        mood, name = self.path.strip('/').split('/'); a = 0
        if name.endswith('.json'): out, code, cut = listing, 200, None
        elif mood == 'gone': out, code, cut = b'no', 404, None
        else:
            r = self.headers.get('Range'); a = int(r[6:].split('-')[0]) if r and mood != 'norange' else 0
            b = body if mood != 'changed' else body[:-1] + bytes([body[-1] ^ 1]); out, code = b[a:], 206 if r and mood != 'norange' else 200; cut = 4_000_000 if mood == 'breaks' else None
        self.send_response(code); self.send_header('Content-Length', str(len(out))); self.end_headers(); self.wfile.write(out[:cut]); self.close_connection = True
http.server.ThreadingHTTPServer(('127.0.0.1', port), H).serve_forever()
