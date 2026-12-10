# chapman-shell

A Quickshell desktop shell for [niri](https://github.com/YaLTeR/niri): a notch/island cluster at the top of the screen, a spotlight launcher, settings, a widget catalog, themes that render into your apps, and a lock screen.

![notch at rest](assets/notch-rest.png)

## Features

- **Notch / island cluster** — lives at the top edge, opens into a home grid of editable buttons (drag, resize, remove). Choose the form in Settings → Island → Shape: attached **notch** or floating **island**. Search always detaches into a floating island.
- **Spotlight** — launcher over the cluster with query support.
- **Settings** — sections for network, sound, display, battery, appearance, wallpapers, notifications, keyboard, lock screen, tiling, island and modules.
- **Catalog & modules** — widget catalog with contact sheets, installable modules.
- **Themes & wallpapers** — palettes and glass settings rendered into app files (ghostty, alacritty, niri, GTK, Qt, zen, nvim). Import themes from ghostty color schemes, manage wallpapers per theme.
- **Lock screen** — idle lock, lock before sleep, suspend later.
- **Usage & battery analytics** — AI subscription/API key usage and battery history sampled by systemd timers.
- **OSD & reactions** — brightness overlay and reaction animations.
- **MCP server** — `chapman-mcp` ships in the package: typed IPC control for AI agents (see below).

![settings, island section](shots/v3d1-settings-island.png)

## Requirements

- NixOS or home-manager on Linux
- niri as the compositor
- quickshell (provided by the module)

## Install

Add the flake input and import the home-manager module:

```nix
{
  inputs.chapman-shell.url = "github:makSimka1105/chapman-shell/v0.1.0";

  # home-manager configuration:
  imports = [ inputs.chapman-shell.homeManagerModules.default ];
  programs.chapman-shell.enable = true;
}
```

The module installs the shell and quickshell, wires systemd user services (shell, usage refresh, battery sampling, idle lock) and ships `niri.kdl` window rules for the shell windows (include it from your niri config).

For local development against a checkout:

```
nixos-rebuild switch --flake . --override-input chapman-shell git+file:///path/to/chapman-shell
```

## Usage

Everything is reachable over IPC against the running shell:

```
chapman-shell ipc notch state          # rest/home + pinned
chapman-shell ipc notch open
chapman-shell ipc settings toggle
chapman-shell ipc spotlight toggleQuery "firefox"
chapman-shell ipc island state         # grid, tiles, rest zones
```

Themes, wallpapers and appearance:

```
chapman-shell theme                    # list, * marks current
chapman-shell theme <id>               # apply
chapman-shell theme import <scheme>    # from a ghostty color scheme
chapman-shell wallpaper <path>         # change wallpaper in the current theme
chapman-shell appearance               # geometry and glass schema
chapman-shell reapply                  # render the current theme again
```

IPC failures are quiet: the CLI prints one line (`Target not found.`, `Function not found.`, `Too few arguments provided (...)`) and exits 0. Probe a target without side effects by calling a method that cannot exist: `chapman-shell ipc <target> __probe__`.

## MCP server

`chapman-mcp` is a stdio MCP server (python3, no dependencies) exposing the shell to AI agents:

| Tool | Does |
|---|---|
| `chapman_status` | unit activity, notch state, open surfaces |
| `chapman_open` | typed open: spotlight, power, settings, themes, catalog, editor |
| `chapman_state` | read notch / island / style state |
| `chapman_ipc` | any live target and method, args as strings |
| `chapman_targets` | probe which targets the running build actually has |

Register it in any MCP client, e.g. pi or codex:

```json
{
  "mcpServers": {
    "chapman": {
      "command": "chapman-mcp",
      "description": "Typed IPC control of chapman-shell"
    }
  }
}
```

## Development

The sandbox runs the shell under a nested headless sway with its own state, so tests never touch the live desktop:

```
bin/chapman-sandbox start --tree       # working tree, copy of live state
bin/chapman-sandbox ipc notch state
bin/chapman-sandbox shot /tmp/frame.png
bin/chapman-sandbox stop
```

Contract tests drive the sandbox and assert on pixels and state:

```
bash tests/shape_contract.sh
bash tests/style_contract.sh
bash tests/layout_contract.sh
```

Set `CHAPMAN_SANDBOX_ID` to run sandboxes in parallel. After any test, `qs list --all` must show exactly one instance: the live one.

## License

MIT, see [LICENSE](LICENSE). Third-party code and its licenses: [LICENSE-THIRD-PARTY](LICENSE-THIRD-PARTY).
