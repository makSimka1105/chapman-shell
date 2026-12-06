// the preview shows today at a fixed time of day, so the rest clock can be compared with the
// live rest bar on any date
const moment = new Date();
moment.setHours(14, 35, 0, 0);

function clock(variant) {
    return { date: moment };
}

function status(variant) {
    return { level: 0.41, charging: false, online: true, strength: 0.8, name: "home-5g" };
}

function workspaces(variant) {
    return { items: [{ idx: 1, is_active: true, hasWindows: true }, { idx: 2, hasWindows: true }, { idx: 3 }, { idx: 4 }] };
}

function equalizer(variant) {
    return { playing: true };
}

function layout(variant) {
    return { code: "EN" };
}

function bluetooth(variant) {
    return { powered: true, linked: true };
}

function battery(variant) {
    return { level: 0.62, charging: true };
}

function wifi(variant) {
    return { online: true, strength: 0.8, name: "home-5g" };
}

function notifications(variant) {
    return { count: 2, dnd: false };
}

function media(variant) {
    return { title: "Midnight City" };
}
