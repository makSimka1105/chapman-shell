#!/usr/bin/env python3
import json
import os
import sys
import time
from pathlib import Path

MINUTE = 60
HOUR = 3600
DAY = 86400
HOURS = 24
DAYS = 10
MAIN_WINDOW = (-4 * HOUR, -20 * MINUTE)
STALE_WINDOW = (-8 * HOUR, -7 * HOUR)


def level_at(offset, window):
    start, end = window
    if offset <= start:
        return 88 - (88 - 46) * (offset + 24 * HOUR) / (start + 24 * HOUR)
    if offset <= end:
        return 46 + (68 - 46) * (offset - start) / (end - start)
    return 68 - (68 - 62) * (offset - end) / -end


def recent(now, window):
    rows = []
    for step in range(288):
        offset = -24 * HOUR + step * 5 * MINUTE
        rows.append({
            "ts": now + offset,
            "level": round(level_at(offset, window or MAIN_WINDOW)),
            "charging": window is not None and window[0] < offset <= window[1],
            "device": "BAT0",
            "main": True,
        })
    for step in range(48):
        rows.append({
            "ts": now - 24 * HOUR + step * 30 * MINUTE,
            "level": round(100 - 13 * step / 47),
            "charging": False,
            "device": "WH-1000XM4",
            "main": False,
        })
    return rows


def older(now, charging):
    rows = []
    for step in range(1, 1441):
        moment = time.localtime(now - 25 * HOUR - step * 10 * MINUTE)
        stamp = int(time.mktime(moment))
        back = (now - stamp) // DAY
        minutes = moment.tm_hour * 60 + moment.tm_min
        base = 70 + (back * 7) % 25
        charging_now = charging and back % 3 != 0 and 12 * 60 <= minutes < 15 * 60
        if charging_now:
            level = base - 8 + (minutes - 12 * 60) / 9
        elif minutes < 12 * 60:
            level = base - minutes / 90
        else:
            level = base + 12 - (minutes - 15 * 60) / 60
        rows.append({"ts": stamp, "level": round(level), "charging": charging_now, "device": "BAT0", "main": True})
    return rows


def write_history(path, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("".join(json.dumps(row, separators=(",", ":")) + "\n" for row in sorted(rows, key=lambda row: row["ts"])))


def write_sysfs(root, status, host):
    nodes = [("BAT0", 62, "Battery", "System")] if host else []
    nodes += [("WH-1000XM4", 87, "Headset", "Device"), ("hidpp_battery_0", 40, "Battery", "Device"), ("AC0", None, "Mains", "System")]
    for name, level, kind, scope in nodes:
        node = root / name
        node.mkdir(parents=True, exist_ok=True)
        (node / "type").write_text(kind + "\n")
        (node / "scope").write_text(scope + "\n")
        if level is None:
            (node / "online").write_text("0\n")
            continue
        (node / "capacity").write_text(str(level) + "\n")
        (node / "status").write_text(status + "\n")


def upower_report(main, peripheral, state="charging"):
    blocks = []
    if main:
        blocks.append(f"Device: /org/freedesktop/UPower/devices/battery_BAT0\n  native-path:          BAT0\n  power supply:         yes\n  battery\n    state:               {state}\n    percentage:          62%\n")
    if peripheral:
        blocks.append("Device: /org/freedesktop/UPower/devices/headset_dev_9c\n  native-path:          dev_9C\n  model:                WH-1000XM4\n  state:               discharging\n    percentage:          87%\n")
    return "".join(blocks)


def write_upower(path, text):
    path.write_text("#!/bin/sh\ncat <<'DUMP'\n" + text + "DUMP\n")
    os.chmod(path, 0o755)


def hour_floor(stamp):
    moment = time.localtime(stamp)
    return int(time.mktime((moment.tm_year, moment.tm_mon, moment.tm_mday, moment.tm_hour, 0, 0, 0, 0, -1)))


def day_floor(stamp):
    moment = time.localtime(stamp)
    return int(time.mktime((moment.tm_year, moment.tm_mon, moment.tm_mday, 0, 0, 0, 0, 0, -1)))


def bucket_means(rows, spans):
    main = [row for row in rows if row["main"]]
    found = {}
    for start, end in spans:
        levels = [row["level"] for row in main if start <= row["ts"] < end]
        if levels:
            found[str(start)] = round(sum(levels) / len(levels))
    return found


def spans(now):
    hourly = [(hour_floor(now) - back * HOUR, hour_floor(now) - (back - 1) * HOUR) for back in range(HOURS + 1, -2, -1)]
    daily = [(day_floor(now - back * DAY), day_floor(now - (back - 1) * DAY)) for back in range(DAYS + 1, -2, -1)]
    return hourly, daily


def usage(now):
    days = {}
    for back in range(12):
        day = time.strftime("%Y-%m-%d", time.localtime(now - back * DAY))
        days[day] = {"codex": {"gpt-test": {"i": 0, "o": 0, "cr": 0, "cw": 0, "eq": 0, "reqs": 20 + back * 5}}}
    hourly = [30 if hour % 4 == 0 else 4 for hour in range(24)]
    report = {
        "fetched_at": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(now)),
        "since": None,
        "window": [],
        "sources": [{"id": "codex", "kind": "subscription", "name": "OpenAI Codex", "color": "#9be37f", "tokens": {"hourly": hourly}}],
        "months": [],
    }
    return days, report


def charge_session(rows):
    charging = [row for row in rows if row["device"] == "BAT0" and row["charging"]]
    return {"from": charging[0]["level"], "to": charging[-1]["level"], "start": charging[0]["ts"], "end": charging[-1]["ts"]}


def full_in_minutes(session, level_now):
    per_hour = (session["to"] - session["from"]) / ((session["end"] - session["start"]) / HOUR)
    return round((100 - level_now) / per_hour * 60)


def main():
    work = Path(sys.argv[1])
    now = int(time.time())
    hourly_spans, daily_spans = spans(now)
    expected = {}
    for name, window in (("main", MAIN_WINDOW), ("stale", STALE_WINDOW)):
        fresh = recent(now, window)
        rows = fresh + older(now, True)
        write_history(work / name / "history.jsonl", rows + [{"ts": now - 40 * DAY, "level": 12, "charging": False, "device": "BAT0", "main": True}])
        write_sysfs(work / name / "sysfs", "Charging" if name == "main" else "Discharging", host=True)
        session = charge_session(fresh)
        expected[name] = {
            "session": session,
            "fullInMinutes": full_in_minutes(session, 62) if name == "main" else -1,
            "hourlyMeans": bucket_means(rows, hourly_spans),
            "dailyMeans": bucket_means(rows, daily_spans),
        }
    write_history(work / "plain/history.jsonl", recent(now, None) + older(now, False))
    write_sysfs(work / "plain/sysfs", "Discharging", host=True)
    write_sysfs(work / "hostonly/sysfs", "Charging", host=True)
    write_upower(work / "upower-full", upower_report(True, True))
    write_upower(work / "upower-discharging", upower_report(True, False, "discharging"))
    write_upower(work / "upower-peripheral", upower_report(False, True))
    days, report = usage(now)
    (work / "usage-days.json").write_text(json.dumps(days, separators=(",", ":")))
    (work / "chapman-usage.json").write_text(json.dumps(report, separators=(",", ":")))
    (work / "expect.json").write_text(json.dumps({
        "device": "BAT0",
        "devices": ["BAT0", "WH-1000XM4"],
        "levelNow": 62,
        "sessionsMin": 6,
        "hourlyRequests": report["sources"][0]["tokens"]["hourly"],
        "dailyRequests": {day: entry["codex"]["gpt-test"]["reqs"] for day, entry in days.items()},
        "staleMinutes": 40 * 24 * 60,
    } | expected, indent=1))


if __name__ == "__main__":
    main()