function leading(year, month) {
    return (new Date(year, month, 1).getDay() + 6) % 7;
}

function days(year, month) {
    return new Date(year, month + 1, 0).getDate();
}

function cells(year, month) {
    const result = [];
    const blanks = leading(year, month);
    for (let index = 0; index < blanks; index++)
        result.push(0);
    for (let day = 1; day <= days(year, month); day++)
        result.push(day);
    while (result.length % 7 !== 0)
        result.push(0);
    return result;
}

function shift(date, days) {
    return new Date(date.getFullYear(), date.getMonth(), date.getDate() + days);
}

function weekdays() {
    const names = [];
    for (let offset = 0; offset < 7; offset++)
        names.push(new Date(2024, 0, 1 + offset).toLocaleDateString(Qt.locale(), "ddd"));
    return names;
}
