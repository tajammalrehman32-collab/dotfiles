# macOS dotfiles

Backup of my macOS window-management setup:

- **AeroSpace** — tiling window manager (`~/.aerospace.toml`)
- **Hammerspoon** — Dock/menu-bar toggles and quit-on-close behaviour (`~/.hammerspoon/init.lua`)

## Key bindings (AeroSpace)

`alt` = Option key.

| Shortcut | Action |
| --- | --- |
| `alt+W` | Close/quit focused window |
| `alt+E` | Open (or focus) Firefox |
| `alt+Enter` | New Terminal window |
| `alt+1` | Minimize focused window |
| `alt+F` | AeroSpace fullscreen (no gaps, same workspace) |
| `alt+Shift+F` | Native macOS fullscreen (own Space) |
| `alt+H/J/K/L` | Focus left/down/up/right |
| `alt+Shift+H/J/K/L` | Move window |
| `alt+-` / `alt+=` | Resize |
| `alt+/` / `alt+,` | Tiles / accordion layout |
| `alt+2…9`, `alt+0` | Workspaces 2…9, and `alt+0` = workspace 1 |
| `alt+Shift+1…9` | Move window to workspace 1…9 |
| `alt+Tab` | Previous workspace |
| `alt+Shift+;` then `Esc` | Service mode / reload config |

Gaps: 8 px between windows, 12 px at screen edges. Change under `gaps` in `.aerospace.toml`.

## Hammerspoon

- `alt+A` — toggle the Dock (and reflow the focused window)
- `alt+Z` — toggle the menu bar (and reflow the focused window)
- `alt+C` — toggle dark / light mode system-wide
- **Quit on close** — when the last window of a regular app is closed, the app quits after 2.5 s (10 s grace period after launch). Audio apps, password managers, Finder, and menu-bar apps are excluded via `KEEP_RUNNING` in `init.lua`.

## Restore on a new Mac

```bash
git clone https://github.com/tajammalrehman32-collab/dotfiles.git
cp dotfiles/.aerospace.toml ~/.aerospace.toml
mkdir -p ~/.hammerspoon
cp -R dotfiles/hammerspoon/. ~/.hammerspoon/
```

Then install AeroSpace and Hammerspoon, grant Accessibility permission, and launch both apps.

## Back up the latest changes

Configs are copied (not symlinked), so after editing the real files run:

```bash
~/dotfiles/backup.sh
```

It copies `~/.aerospace.toml` and `~/.hammerspoon/` into this repo, commits, and pushes.
