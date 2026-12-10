# chapman-shell

Режим: личный

Quickshell-шелл для niri: челка/остров, spotlight, настройки, каталог виджетов, темы, лок.
Публичный репо (github:makSimka1105/chapman-shell), MIT. Доки для людей: README.md.

## Карта

- `shell/` — QML: core (Settings, IslandConfig, ConfigStore), modules (notch, settings, catalog, ...), services (Theme, Apps), widgets, defaults (settings.json, island.json).
- `bin/` — CLI: chapman-shell (темы/обои/ipc), chapman-mcp (MCP-сервер), chapman-sandbox, chapman-usage, chapman-pick.
- `nix/` — package.nix (bin линкуется в $out/bin), module.nix (home-manager: сервисы, niri.kdl).
- `tests/` — sandbox-контракты по пикселям и state; `catalog/`, `themes/`, `modules/` — контент.

## Сборка и запуск

- Пакет: `nix build .#default`. Живой шелл ставится из dotfiles (flake input), не из чекаута.
- Локальная разработка против чекаута: `--override-input chapman-shell git+file:///home/maksibon/projects/chapman-shell`.
- Новая настройка: ключ в `shell/defaults/*.json` + строка в секции `shell/modules/settings/sections/` (прецедент: shape в IslandSection.qml). Чтение/запись через ConfigStore-синглтоны.

## Системный контекст

- Запуск: `systemctl --user start chapman-shell`, проверка: `systemctl --user is-active chapman-shell` = active.
- Окно: поверхности поднимаются IPC (`settings toggle`, `spotlight toggle`), состояние: `chapman-shell ipc notch state`.
- IPC/CLI: `chapman-shell ipc <target> <method>`; ошибки тихие (одна строка, exit 0), probe: `__probe__`. Живые таргеты: `chapman_targets` из chapman MCP.
- Изоляция: `bin/chapman-sandbox start|stop`, `CHAPMAN_SANDBOX_ID=<id>` для параллельных; живое состояние не трогать, sandbox-state назад не копировать.
- Проверка: контракты `bash tests/<name>_contract.sh`; после тестов `qs list --all` даёт ровно один живой экземпляр.
- Доки: `~/.agents/skills/desktop-control/references/{niri,chapman,system-mcp}.md`, chapman MCP и system MCP.

## Тесты

- Контракты сами поднимают sandbox, пишут конфиги внутри sandbox-root, снимают кадры, стопают по trap.
- Тема-фикстура: colors.json должен существовать ДО старта шелла в sandbox (Theme.qml не ретраит), прецедент variants_a_contract.sh.
- Зелёное: exit 0 контракта; layout допускает 3 штатных skip (pointer-gesture ограничения).
