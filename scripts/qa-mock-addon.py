"""mitmproxy addon that serves scripted GoScope meter responses.

The live OpenCode Go API cannot produce a 403, a near-limit or at-limit
reading, or a rate-limited window on demand. Run this addon behind the system
HTTPS proxy to stage those states for the checks in docs/manual-qa.md.

Usage:

    mkdir -p /tmp/goscope-qa
    GOSCOPE_QA_MOCK_STATE=/tmp/goscope-qa/state.json \
        mitmdump -q --listen-port 8080 -s scripts/qa-mock-addon.py

Then trust `~/.mitmproxy/mitmproxy-ca-cert.pem` for TLS and point the active
network service at 127.0.0.1:8080. Revert both when the session ends.

State file (default `/tmp/goscope-qa/state.json`):

    {"code": 200,
     "body": {"usage": {
         "rolling": {"status": "ok", "percent": 5,
                     "resetsAt": "2026-12-06T20:00:00.000Z"},
         "weekly":  {"status": "ok", "percent": 13,
                     "resetsAt": "2026-12-07T00:00:00.000Z"},
         "monthly": {"status": "ok", "percent": 51,
                     "resetsAt": "2027-01-05T08:58:00.000Z"}}},
     "delay": 0.0,
     "mode": "ok"}

`code` applies to the meter endpoint only; other hosts pass through to the
real API. `status: "rate-limited"` renders as at limit. `delay` holds the reply
and widens in-flight test windows. `mode: "transport"` resets the connection,
but note that URLSession transparently retries a reset, which can still end in
a 200; to force the offline state, stop the proxy instead of resetting.

Every meter request appends to `requests.log` beside the state file:

    2026-12-06T20:09:21.068 REQ /inference/go/v1/usage delay=0.0
    2026-12-06T20:09:21.070 SENT code=200
"""

import asyncio
import json
import os
from datetime import datetime

from mitmproxy import http

METER_PATH = "/inference/go/v1/usage"
DEFAULT_STATE = "/tmp/goscope-qa/state.json"


def state_path():
    return os.environ.get("GOSCOPE_QA_MOCK_STATE", DEFAULT_STATE)


def log_path():
    return os.path.join(os.path.dirname(state_path()), "requests.log")


def timestamp():
    return datetime.now().isoformat(timespec="milliseconds")


def append_log(line):
    os.makedirs(os.path.dirname(log_path()), exist_ok=True)
    with open(log_path(), "a") as handle:
        handle.write(line + "\n")


def load_state():
    try:
        with open(state_path()) as handle:
            return json.load(handle)
    except (OSError, ValueError):
        return {"code": 200, "body": {}, "delay": 0.0}


class MockMeter:
    async def request(self, flow):
        if METER_PATH not in flow.request.path:
            return

        state = load_state()
        delay = float(state.get("delay") or 0)
        append_log(f"{timestamp()} REQ {flow.request.path} delay={delay}")
        if delay:
            await asyncio.sleep(delay)

        if state.get("mode") == "transport":
            append_log(f"{timestamp()} SENT transport-reset")
            flow.error = __import__("mitmproxy.flow", fromlist=["Error"]).Error(
                "Connection reset by GoScope QA mock"
            )
            return

        body = json.dumps(state.get("body") or {}).encode()
        flow.response = http.Response.make(
            int(state.get("code") or 200),
            body,
            {"Content-Type": "application/json"},
        )
        append_log(f"{timestamp()} SENT code={flow.response.status_code}")


addons = [MockMeter()]
