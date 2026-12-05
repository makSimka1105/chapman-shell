#!/usr/bin/env python3
import json
import os
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

control_path, log_path = sys.argv[1], sys.argv[2]
state = {"now": "de-4"}

SERVERS = ["de-4", "de-3", "de-2", "nl-1", "nl-2", "fi-1", "se-1", "us-1", "us-2", "jp-1", "sg-1"]


def control():
    try:
        with open(control_path) as file:
            return json.load(file)
    except (OSError, ValueError):
        return {"mode": "up"}


def put_delay():
    try:
        return max(0.0, float(control().get("putDelay", 0)))
    except (TypeError, ValueError):
        return 0.0


def reject_put():
    return control().get("rejectPut") is True


def log(line):
    with open(log_path, "a") as file:
        file.write(line + "\n")


def group():
    proxies = {"proxy": {"type": "Selector", "now": state["now"], "all": SERVERS}}
    for name in SERVERS:
        proxies[name] = {"type": "Shadowsocks", "history": [] if name == "nl-2" else [{"time": "2026-12-04T02:00:00Z", "delay": 40 + SERVERS.index(name) * 7}]}
    return {"proxies": proxies}


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def reply(self, code, body, content_type="application/json"):
        payload = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_GET(self):
        log("GET " + self.path)
        if control().get("mode") == "down":
            self.reply(503, "", "text/plain")
            return
        if self.path == "/proxies":
            self.reply(200, json.dumps(group()))
            return
        self.reply(404, "{}")

    def do_PUT(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length).decode()
        log("PUT " + self.path + " " + body)
        time.sleep(put_delay())
        if reject_put() or control().get("mode") == "down":
            self.reply(503, "", "text/plain")
            return
        if self.path != "/proxies/proxy":
            self.reply(404, "{}")
            return
        try:
            name = json.loads(body)["name"]
        except (ValueError, KeyError, TypeError):
            self.reply(400, "{}")
            return
        if name not in SERVERS:
            self.reply(400, "{}")
            return
        state["now"] = name
        self.reply(204, "")

    def log_message(self, *args):
        pass


server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
print(server.server_address[1], flush=True)
server.serve_forever()