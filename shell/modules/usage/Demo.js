function pad(value) {
    return (value < 10 ? "0" : "") + value;
}

function isoDay(offset) {
    const moment = new Date(Date.now() + offset * 86400000);
    return moment.getFullYear() + "-" + pad(moment.getMonth() + 1) + "-" + pad(moment.getDate());
}

function isoHours(hours) {
    return new Date(Date.now() + hours * 3600000).toISOString();
}

function window(id, label, used, span, hours) {
    return { id: id, label: label, used: used, span_seconds: span, resets_at: isoHours(hours) };
}

function tokens(daily) {
    return {
        daily: {
            i: daily,
            o: daily.map(value => Math.round(value / 4)),
            cr: daily.map(value => Math.round(value / 3)),
            cw: daily.map(() => 0),
            reqs: daily.map(value => Math.round(value / 3000)),
            eq: daily.map(value => Math.round(value / 4000))
        },
        hourly: Array.from({ length: 24 }, (unused, hour) => hour % 4),
        eq_7d: 0.9,
        models: [{ model: "qwen3-coder-plus", i: 420000, o: 96000, cr: 120000, cw: 0, reqs: 14, eq: 0.42, p: [0.3, 1.2, 0.06, 0.3] }]
    };
}

function history(days, daily) {
    const weeks = [3, 2, 1, 0].map(back => ({
        from: isoDay(-6 - back * 7),
        i: back === 0 ? daily.reduce((sum, value) => sum + value, 0) : 720000 + back * 40000,
        o: back === 0 ? daily.reduce((sum, value) => sum + Math.round(value / 4), 0) : 180000 + back * 9000,
        reqs: 90 + back * 6,
        eq: 1.2 + back * 0.1
    }));
    return { days: days, i: daily, o: daily.map(value => Math.round(value / 4)), weeks: weeks, models: tokens(daily).models };
}

function source(id, kind, name, color, provider, live, status, daily) {
    return { id: id, kind: kind, name: name, color: color, provider: provider, live: live, status: status, tokens: tokens(daily) };
}

function demoState(variant) {
    const share = variant === "exhausted" ? 1 : variant === "warn" ? 0.78 : 0.22;
    const days = [-6, -5, -4, -3, -2, -1, 0].map(offset => isoDay(offset));
    const limit = 10;
    const spend = Math.round(share * limit * 100) / 100;
    const codex = source("codex", "subscription", "OpenAI Codex", "#9be37f", "openai", {
        windows: [window("five_hour", "5 h", share, 18000, 3), window("seven_day", "7 d", share, 604800, 96)],
        plan: "plus"
    }, "ok", [64000, 88000, 72000, 120000, 91000, 54000, 76000]);
    codex.history = history(days, codex.tokens.daily.i);
    return {
        fetched_at: new Date().toISOString(),
        since: null,
        window: days,
        months: [],
        sources: [
            source("openrouter", "key", "OpenRouter", "#8fb4ff", "openrouter", {
                spend: spend,
                limit: limit,
                remaining: Math.round((limit - spend) * 100) / 100,
                currency: "USD",
                resets_at: isoHours(288),
                usage_daily: 0.2,
                usage_weekly: 1.1,
                usage_monthly: 3.4,
                free_model_daily_requests: { used: 3, limit: 50, remaining: 47 },
                is_free_tier: false
            }, "ok", [32000, 51000, 28000, 64000, 47000, 19000, 38000]),
            codex,
            source("qwen-token-plan", "gateway", "Qwen token-plan", "#6fd3e8", "qwen", {
                state: variant === "exhausted" ? "dead" : "active",
                models: 23
            }, variant === "exhausted" ? "key dead" : "ok", [21000, 34000, 18000, 44000, 39000, 12000, 26000])
        ]
    };
}

function variants() {
    return ["ok", "warn", "exhausted"];
}