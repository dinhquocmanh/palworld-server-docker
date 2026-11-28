#!/usr/bin/env python3
import json, os, sys, urllib.request
level = sys.argv[1] if len(sys.argv) > 1 else 'INFO'
message = sys.argv[2] if len(sys.argv) > 2 else ''
url = os.environ.get('WEBHOOK_URL', '')
if not url:
    raise SystemExit(0)
payload = json.dumps({'username': 'Palworld Wine', 'content': f'[{level}] {message[:1800]}'}).encode()
request = urllib.request.Request(url, data=payload, headers={'Content-Type': 'application/json', 'User-Agent': 'palworld-server-wine'})
with urllib.request.urlopen(request, timeout=10) as response:
    if not 200 <= response.status < 300:
        raise RuntimeError(f'webhook returned HTTP {response.status}')
