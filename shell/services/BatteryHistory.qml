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
    readonly property int freshnessSeconds: 1800
    readonly property int shortestSession: 300

    readonly property string home: Quickshell.env("HOME")
    readonly property string historyPath: Quickshell.env("CHAPMAN_BATTERY_HISTORY") || root.home + "/.local/share/chapman-shell/battery-history.jsonl"
    readonly property string summaryPath: root.historyPath.substring(0, root.historyPath.lastIndexOf("/")) + "/battery-summary.json"
    readonly property string usagePath: root.home + "/.local/share/chapman-shell/usage-days.json"
    readonly property string reportPath: Quickshell.env("XDG_RUNTIME_DIR") + "/chapman-usage.json"

    readonly property var summary: root.parsed(summaryFile.text(), {})
    readonly property var days: root.parsed(daysFile.text(), {})
    readonly property var report: root.parsed(reportFile.text(), {})
    readonly property bool daily: root.span === "10d"
    readonly property var buckets: root.daily ? (root.summary.daily ?? []) : (root.summary.hourly ?? [])
    readonly property bool empty: root.buckets.length === 0
    readonly property var points: root.buckets.map((bucket, index) => root.merge(bucket, index))
    readonly property var levels: root.points.map(point => point.level)
    readonly property var usage: root.points.map(point => point.usage)
    readonly property var marks: root.points.map(point => point.charging)
    readonly property var labels: root.points.map(point => point.label)
    readonly property var captions: root.points.map(point => point.caption)
    readonly property var starts: root.points.map(point => point.start)
    readonly property bool usageIncomplete: root.points.some(point => point.usage < 0)
    readonly property real usageCeiling: root.daily ? root.dayCap : root.hourCap
    readonly property var sessions: (root.summary.sessions ?? []).filter(session => session.main)
    readonly property string device: root.summary.device ?? ""
    readonly property var devices: root.summary.devices ?? []
    readonly property int levelNow: root.summary.levelNow ?? 0
    readonly property int sessionCount: root.windowSessions()
    readonly property int fullInMinutes: root.estimate()

    function parsed(text, fallback) {
        return text === "" ? fallback : JSON.parse(text);
    }

    function merge(bucket, index) {
        const moment = new Date(bucket.start * 1000);
        return {
            start: bucket.start,
            end: bucket.end,
            label: root.daily ? Qt.formatDate(moment, "ddd").charAt(0) : index % 3 === 0 ? Qt.formatTime(moment, "HH") : "",
            caption: root.daily ? Qt.formatDate(moment, "dd.MM") : "",
            level: bucket.level ?? -1,
            charging: bucket.charging === true,
            usage: root.usageAt(moment)
        };
    }

    function usageAt(moment) {
        if (root.daily) {
            const day = Qt.formatDate(moment, "yyyy-MM-dd");
            if (root.days[day] === undefined)
                return -1;
            return Math.min(root.dayCap, root.dailyRequests(day) * root.minutesPerRequest);
        }
        if (Qt.formatDate(moment, "yyyy-MM-dd") !== root.reportDay())
            return -1;
        return Math.min(root.hourCap, root.hourlyRequests(moment.getHours()) * root.minutesPerRequest);
    }

    function reportDay() {
        return root.report.fetched_at === undefined ? "" : Qt.formatDate(new Date(root.report.fetched_at), "yyyy-MM-dd");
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
        const now = Date.now() / 1000;
        const rated = root.sessions.filter(session => session.delta > 0 && session.end - session.start >= root.shortestSession && now - session.end <= root.freshnessSeconds);
        const last = rated[rated.length - 1];
        if (last === undefined)
            return -1;
        const perHour = last.delta / ((last.end - last.start) / 3600);
        return Math.round((100 - root.levelNow) / perHour * 60);
    }

    function windowSessions() {
        if (root.points.length === 0)
            return 0;
        const first = root.points[0].start;
        const last = root.points[root.points.length - 1].end;
        return root.sessions.filter(session => session.start < last && session.end >= first).length;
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
            usageIncomplete: root.usageIncomplete,
            labels: root.labels,
            captions: root.captions,
            starts: root.starts,
            levels: root.levels,
            usage: root.usage,
            charging: root.marks,
            sessions: root.sessions.map(session => ({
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
        id: summaryFile

        path: root.summaryPath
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