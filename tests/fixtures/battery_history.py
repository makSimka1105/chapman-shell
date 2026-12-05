#!/usr/bin/env python3
import json
import sys
import time
from pathlib import Path

MINUTE = 60
HOUR = 3600
DAY = 86400


def level_at(offset):
    if offset < -14 * HOUR:
        return 88 - (88 - 46) * (offset + 24 * HOUR) / (10 * HOUR)
    if offset <= -11 * HOUR:
        return 46 + (78 - 46) * (offset + 14 * HOUR) / (3 * HOUR)
    return 78 - (78 - 62) * (offset + 11 * HOUR) / (11 * HOUR)


def recent(now, charging):
    rows = []
    for step in range(288):
        offset = -24 * HOUR + step * 5 * MINUTE
        rows.append({
            "ts": now + offset,
            "level": round(level_at(offset)),
            "charging": charging and -14 * HOUR <= offset <= -11 * HOUR,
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
    for step in range(1, 480):
        moment = time.localtime(now - 25 * HOUR - step * 30 * MINUTE)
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


def write_sysfs(root, status):
    for name, level, kind in (("BAT0", 62, "Battery"), ("WH-1000XM4", 87, "Headset"), ("AC0", None, "Mains")):
        node = root / name
        node.mkdir(parents=True, exist_ok=True)
        (node / "type").write_text(kind + "\n")
        if level is None:
            (node / "online").write_text("0\n")
            continue
        (node / "capacity").write_text(str(level) + "\n")
        (node / "status").write_text(status + "\n")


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
    return days, report, hourly


def main():
    work = Path(sys.argv[1])
    now = int(time.time())
    write_history(work / "history.jsonl", recent(now, True) + older(now, True) + [{"ts": now - 40 * DAY, "level": 12, "charging": False, "device": "BAT0", "main": True}])
    write_sysfs(work / "sysfs", "Charging")
    write_history(work / "plain/history.jsonl", recent(now, False) + older(now, False))
    write_sysfs(work / "plain/sysfs", "Discharging")
    days, report, hourly = usage(now)
    (work / "usage-days.json").write_text(json.dumps(days, separators=(",", ":")))
    (work / "chapman-usage.json").write_text(json.dumps(report, separators=(",", ":")))
    (work / "expect.json").write_text(json.dumps({
        "device": "BAT0",
        "devices": ["BAT0", "WH-1000XM4"],
        "levelNow": 62,
        "recent": {"from": 46, "to": 78, "start": now - 14 * HOUR, "end": now - 11 * HOUR},
        "ratePerHour": 32 / 3,
        "fullInMinutes": round((100 - 62) / (32 / 3) * 60),
        "sessionsMin": 6,
        "hourlyRequests": hourly,
        "dailyRequests": {day: entry["codex"]["gpt-test"]["reqs"] for day, entry in days.items()},
        "staleMinutes": 40 * 24 * 60,
    }, indent=1))


if __name__ == "__main__":
    main()