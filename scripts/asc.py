#!/usr/bin/env python3
"""Tiny App Store Connect API helper. Usage: asc.py GET /v1/apps/ID  |  asc.py POST /v1/... '{json}'"""
import json, os, sys, time, urllib.request, urllib.error
import jwt

KEY_ID, ISSUER = "HV4UQFXG9B", "38d878b7-29d1-4866-9940-4441223e9f96"
with open(os.path.expanduser(f"~/.appstoreconnect/private_keys/AuthKey_{KEY_ID}.p8")) as f:
    key = f.read()
token = jwt.encode({"iss": ISSUER, "iat": int(time.time()), "exp": int(time.time()) + 1200, "aud": "appstoreconnect-v1"},
                   key, algorithm="ES256", headers={"kid": KEY_ID})
method, path = sys.argv[1], sys.argv[2]
body = sys.argv[3].encode() if len(sys.argv) > 3 else None
req = urllib.request.Request("https://api.appstoreconnect.apple.com" + path, data=body, method=method,
                             headers={"Authorization": f"Bearer {token}", "Content-Type": "application/json"})
try:
    with urllib.request.urlopen(req) as r:
        out = r.read().decode()
        print(r.status, out if out else "")
except urllib.error.HTTPError as e:
    print(e.code, e.read().decode())
    sys.exit(1)
