pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string span: "24h"

    readonly property int minutesPerRequest: 2
    readonly property int hourCap: 60
    readonly property int dayCap: 480

    readonly property string home: Quickshell.env("HOME")
    readonly property string historyPath: Quickshell.env("CHAPMAN_BATTERY_HISTORY") || root.home + "/.local/share/chapman-shell/battery-history.jsonl"
    readonly property string sessionsPath: root.historyPath.substring(0, root.historyPath.lastIndexOf("/")) + "/battery-sessions.json"
    readonly property string usagePath: root.home + "/.local/share/chapman-shell/usage-days.json"
    readonly property string reportPath: Quickshell.env("XDG_RUNTIME_DIR") + "/chapman-usage.json"

    readonly property var samples: root.rows(history.text())
    readonly property var sessions: root.parsed(sessionsFile.text(), {}).sessions ?? []
    readonly property var days: root.parsed(daysFile.text(), {})
    readonly property var report: root.parsed(reportFile.text(), {})
    readonly property var devices: root.deviceList()
    readonly property string device: root.mainDevice()
    readonly property bool empty: root.samples.length === 0
    readonly property var points: root.empty ? [] : root.span === "10d" ? root.dayPoints() : root.hourPoints()
    readonly property var levelValues: root.points.map(point => point.level)
    readonly property var usageValues: root.points.map(point => point.usage)
    readonly property var chargingMarks: root.points.map(point => point.charging)
    readonly property var labels: root.points.map(point => point.label)
    readonly property var captions: root.points.map(point => point.caption)
    readonly property real usageCeiling: root.span === "10d" ? root.dayCap : root.hourCap
    readonly property bool daily: root.span === "10d"

    readonly property int levelNow: root.latest()?.level ?? 0
    readonly property int fullInMinutes: root.estimate()
    readonly property int sessionCount: root.sessionsInSpan()

    function rows(text) {
        return text.split("\n").filter(line => line !== "").map(line => JSON.parse(line));
    }

    function parsed(text, fallback) {
        return text === "" ? fallback : JSON.parse(text);
    }

    function deviceList() {
        const names = [];
        for (const row of root.samples) {
            if (!names.includes(row.device))
                names.push(row.device);
        }
        return names;
    }

    function mainDevice() {
        const rank = {};
        for (const row of root.samples)
            rank[row.device] = (rank[row.device] ?? 0) + (row.main ? 1000 : 1);
        return Object.keys(rank).sort((left, right) => rank[right] - rank[left])[0] ?? "";
    }

    function mainSamples() {
        return root.samples.filter(row => row.device === root.device);
    }

    function mainSessions() {
        return root.sessions.filter(session => session.device === root.device);
    }

    function latest() {
        return root.mainSamples().reduce((newest, row) => newest === null || row.ts > newest.ts ? row : newest, null);
    }

    function hourEdge() {
        const now = new Date();
        return new Date(now.getFullYear(), now.getMonth(), now.getDate(), now.getHours()).getTime();
    }

    function hourPoints() {
        const edge = root.hourEdge();
        const points = [];
        for (let back = 23; back >= 0; back--) {
            const start = edge - back * 3600000;
            const moment = new Date(start);
            points.push({
                start: start,
                span: 3600000,
                label: back % 3 === 0 ? Qt.formatTime(moment, "HH") : "",
                caption: "",
                levels: [],
                usage: root.today(moment) ? root.hourlyRequests(moment.getHours()) : 0,
                cap: root.hourCap
            });
        }
        return root.settle(points);
    }

    function dayPoints() {
        const now = new Date();
        const points = [];
        for (let back = 9; back >= 0; back--) {
            const start = new Date(now.getFullYear(), now.getMonth(), now.getDate() - back).getTime();
            const moment = new Date(start);
            points.push({
                start: start,
                span: 86400000,
                label: Qt.formatDate(moment, "ddd").charAt(0),
                caption: Qt.formatDate(moment, "dd.MM"),
                levels: [],
                usage: root.dailyRequests(Qt.formatDate(moment, "yyyy-MM-dd")),
                cap: root.dayCap
            });
        }
        return root.settle(points);
    }

    function settle(points) {
        for (const row of root.mainSamples()) {
            const index = Math.floor((row.ts * 1000 - points[0].start) / points[0].span);
            if (index >= 0 && index < points.length)
                points[index].levels.push(row.level);
        }
        const sessions = root.mainSessions();
        return points.map(point => ({
            start: point.start,
            span: point.span,
            label: point.label,
            caption: point.caption,
            level: point.levels.length === 0 ? -1 : Math.round(point.levels.reduce((sum, value) => sum + value, 0) / point.levels.length),
            usage: Math.min(point.cap, Math.round(point.usage * root.minutesPerRequest)),
            charging: sessions.some(session => session.start * 1000 < point.start + point.span && session.end * 1000 >= point.start)
        }));
    }

    function today(moment) {
        return Qt.formatDate(moment, "yyyy-MM-dd") === Qt.formatDate(new Date(), "yyyy-MM-dd");
    }

    function hourlyRequests(hour) {
        return (root.report.sources ?? []).reduce((sum, source) => sum + (source.tokens?.hourly?.[hour] ?? 0), 0);
    }

    function dailyRequests(day) {
        let total = 0;
        for (const models of Object.values(root.days[day] ?? {}))
            for (const entry of Object.values(models))
                total += entry.reqs ?? 0;
        return total;
    }

    function estimate() {
        const rated = root.mainSessions().filter(session => session.delta > 0 && session.end > session.start);
        const last = rated[rated.length - 1];
        if (last === undefined)
            return -1;
        const perHour = last.delta / ((last.end - last.start) / 3600);
        if (!(perHour > 0))
            return -1;
        return Math.round((100 - root.levelNow) / perHour * 60);
    }

    function sessionsInSpan() {
        if (root.points.length === 0)
            return 0;
        const first = root.points[0].start;
        const last = root.points[root.points.length - 1].start + root.points[0].span;
        return root.mainSessions().filter(session => session.start * 1000 < last && session.end * 1000 >= first).length;
    }

    function state() {
        return {
            span: root.span,
            empty: root.empty,
            device: root.device,
            devices: root.devices,
            levelNow: root.levelNow,
            fullInMinutes: root.fullInMinutes,
            sessionsInSpan: root.sessionCount,
            usageCeiling: root.usageCeiling,
            labels: root.labels,
            captions: root.captions,
            levels: root.levelValues,
            usage: root.usageValues,
            charging: root.chargingMarks,
            sessions: root.mainSessions().map(session => ({
                start: session.start,
                end: session.end,
                from: session.from,
                to: session.to,
                delta: session.delta,
                open: session.open
            }))
        };
    }

    FileView {
        id: history

        path: root.historyPath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    FileView {
        id: sessionsFile

        path: root.sessionsPath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    FileView {
        id: daysFile

        path: root.usagePath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }

    FileView {
        id: reportFile

        path: root.reportPath
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
}