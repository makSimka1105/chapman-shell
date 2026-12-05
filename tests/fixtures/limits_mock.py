#!/usr/bin/env python3
import json
import sys
import time
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(sys.argv[1])
MODELS = [{"id": f"qwen3-test-{index}", "object": "model", "owned_by": "test"} for index in range(23)]


def mode():
    try:
        return json.loads((ROOT / "mode.json").read_text())
    except (OSError, ValueError):
        return {}


def hits():
    try:
        return json.loads((ROOT / "hits.json").read_text())
    except (OSError, ValueError):
        return {}


def count(name):
    counters = hits()
    counters[name] = counters.get(name, 0) + 1
    (ROOT / "hits.json").write_text(json.dumps(counters))


def resets_at(days):
    return (datetime.now(timezone.utc) + timedelta(days=days)).isoformat(timespec="seconds")


def openrouter():
    return {"data": {
        "label": "test key",
        "limit": 10.0,
        "limit_reset": resets_at(12),
        "limit_remaining": 9.5,
        "usage": 5.0,
        "usage_daily": 0.2,
        "usage_weekly": 1.1,
        "usage_monthly": 3.4,
        "effective_budget": {
            "scope": "key_period",
            "limit_usd": 10.0,
            "spend_usd": 0.5,
            "remaining_usd": 9.5,
            "reset_interval": "monthly",
            "resets_at": resets_at(12),
        },
        "free_model_daily_requests": {"used": 3, "limit": 50, "remaining": 47},
        "is_free_tier": False,
    }}


def codex():
    if mode().get("codex") == "unauthorized":
        return 401, {"error": {"message": "unauthorized"}}
    return 200, {
        "plan_type": "plus",
        "rate_limit": {
            "allowed": True,
            "limit_reached": False,
            "primary_window": {
                "used_percent": 42,
                "limit_window_seconds": 18000,
                "reset_after_seconds": 9000,
                "reset_at": int(time.time()) + 9000,
            },
            "secondary_window": {
                "used_percent": 61,
                "limit_window_seconds": 604800,
                "reset_after_seconds": 200000,
                "reset_at": int(time.time()) + 200000,
            },
        },
        "credits": {"has_credits": True, "balance": None},
    }


def qwen():
    if mode().get("qwen") == "dead":
        return 401, {"error": {"message": "invalid api key"}}
    return 200, {"object": "list", "data": MODELS}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = self.path.split("?")[0]
        agent = self.headers.get("User-Agent") or ""
        if agent == "" or agent.startswith("Python-urllib"):
            code, body = 403, {"error": {"message": "agent rejected"}}
        elif path == "/openrouter/key":
            count("openrouter")
            code, body = 200, openrouter()
        elif path == "/openrouter/models":
            code, body = 200, {"data": [{"id": "qwen/qwen3-coder", "pricing": {"prompt": "0.0000003", "completion": "0.0000012", "input_cache_read": "0.00000006"}}]}
        elif path == "/codex/usage":
            count("codex")
            code, body = codex()
        elif path == "/qwen/models":
            count("qwen")
            code, body = qwen()
        else:
            code, body = 404, {"error": {"message": "not found"}}
        data = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        pass


server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
(ROOT / "port").write_text(str(server.server_address[1]))
server.serve_forever()