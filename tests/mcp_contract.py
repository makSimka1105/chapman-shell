#!/usr/bin/env python3
"""Contract test for bin/chapman-mcp: MCP handshake, tool catalog and read tools."""

import json
import subprocess
import sys

SERVER = "bin/chapman-mcp"
FAILURES = []


def call(lines):
    done = subprocess.run(
        [sys.executable, SERVER],
        input="\n".join(json.dumps(line) for line in lines) + "\n",
        capture_output=True,
        text=True,
        timeout=120,
    )
    replies = [json.loads(line) for line in done.stdout.splitlines() if line.strip()]
    return done, replies


def request(method, params=None, request_id=1):
    message = {"jsonrpc": "2.0", "id": request_id, "method": method}
    if params is not None:
        message["params"] = params
    return message


def tool_result(reply):
    return json.loads(reply["result"]["content"][0]["text"])


def check(name, condition, detail=""):
    if condition:
        print("PASS %s" % name)
    else:
        FAILURES.append(name)
        print("FAIL %s %s" % (name, detail))


def main():
    lines = [
        request("initialize", {"capabilities": {}}),
        request("tools/list", request_id=2),
        request("tools/call", {"name": "chapman_status", "arguments": {}}, request_id=3),
        request("tools/call", {"name": "chapman_targets", "arguments": {}}, request_id=4),
        request("tools/call", {"name": "chapman_state", "arguments": {"what": "notch"}}, request_id=5),
        request(
            "tools/call",
            {"name": "chapman_ipc", "arguments": {"target": "no-such-target", "method": "state"}},
            request_id=6,
        ),
    ]
    done, replies = call(lines)

    check("exit_zero", done.returncode == 0, "exit %d stderr %s" % (done.returncode, done.stderr[:200]))
    check("reply_count", len(replies) == 6, "got %d replies" % len(replies))
    by_id = {reply.get("id"): reply for reply in replies}

    init = by_id.get(1, {}).get("result", {})
    check(
        "initialize",
        init.get("protocolVersion") == "2024-11-05"
        and init.get("serverInfo", {}).get("name") == "chapman-mcp",
        str(init)[:200],
    )

    tools = [tool["name"] for tool in by_id.get(2, {}).get("result", {}).get("tools", [])]
    expected = ["chapman_status", "chapman_open", "chapman_state", "chapman_ipc", "chapman_targets"]
    check("tools_list", sorted(tools) == sorted(expected), "tools: %s" % tools)

    status = tool_result(by_id.get(3, {}))
    check("status_ok", status.get("ok") is True, str(status)[:200])
    check("status_shell", "active" in status.get("shell", {}), str(status)[:200])

    targets = tool_result(by_id.get(4, {}))
    check("targets_ok", targets.get("ok") is True and "targets" in targets, str(targets)[:200])

    state = tool_result(by_id.get(5, {}))
    check("state_notch", state.get("ok") is True and state.get("state"), str(state)[:200])

    bad = tool_result(by_id.get(6, {}))
    check(
        "ipc_bad_target",
        bad.get("ok") is False and "Target not found" in bad.get("error", ""),
        str(bad)[:200],
    )

    if FAILURES:
        print("FAILED: %s" % ", ".join(FAILURES))
        return 1
    print("OK: all checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
