# macOS dotfiles

Backup of my macOS window-management setup:

- **AeroSpace** — tiling window manager (`~/.aerospace.toml`)
- **Hammerspoon** — Dock/menu-bar toggles and quit-on-close behaviour (`~/.hammerspoon/init.lua`)

## Backed-up apps (`apps/`)

Installable app backups for setting up another Mac. Sources are included where available.

| App | What it is | Backup file | Upstream |
| --- | --- | --- | --- |
| DNS Switcher | Menu-bar DNS preset switcher (AdGuard, Cloudflare, Google, Quad9, OpenDNS, CleanBrowsing) | `apps/DNS-Switcher.zip` — built app + Swift source | built locally |
| Sheer 1.4.2 | Tahoe-style transparent menu bar for macOS 15 Sequoia | `apps/Sheer-1.4.2-source.zip` — source; built app in the [release](https://github.com/tajammalrehman32-collab/dotfiles/releases/tag/sheer-transparent-menubar-v1.0.0) | [AzurLiu/sheer](https://github.com/AzurLiu/sheer) (MIT) |
| Gray Dither v1 (weak) | Fine grey dither overlay that hides colour banding on 6-bit panels | `apps/Gray-Dither-v1-weak.app.zip` | [gray-dither](https://github.com/tajammalrehman32-collab/gray-dither) |
| Stats 3.1.4 (iStats) | Menu-bar system monitor: sensors, CPU, GPU, RAM, network, fans (universal: Intel + Apple Silicon) | `apps/Stats-3.1.4.app.zip` | [exelban/stats](https://github.com/exelban/stats) (MIT) |

### Install the backed-up apps

```bash
git clone https://github.com/tajammalrehman32-collab/dotfiles.git
cd dotfiles

# DNS Switcher
unzip apps/DNS-Switcher.zip
cp -R "DNS-Switcher/DNS Switcher.app" /Applications/
xattr -dr com.apple.quarantine "/Applications/DNS Switcher.app"

# Gray Dither
unzip apps/Gray-Dither-v1-weak.app.zip -d /tmp/gray-dither
cp -R "/tmp/gray-dither/Gray Dither v1 (weak).app" /Applications/
xattr -dr com.apple.quarantine "/Applications/Gray Dither v1 (weak).app"

# Stats (iStats)
ditto -x -k apps/Stats-3.1.4.app.zip /Applications/
xattr -dr com.apple.quarantine /Applications/Stats.app

# Sheer 1.4.2 (macOS 15 Sequoia)
curl -L -o /tmp/Sheer.dmg https://github.com/tajammalrehman32-collab/dotfiles/releases/download/sheer-transparent-menubar-v1.0.0/Sheer-Transparent-MenuBar.dmg
hdiutil attach /tmp/Sheer.dmg
cp -R "/Volumes/Sheer/Sheer.app" /Applications/
hdiutil detach /Volumes/Sheer
xattr -dr com.apple.quarantine /Applications/Sheer.app
```

Use `sudo` if `/Applications` is not writable. DNS Switcher, Gray Dither and Sheer are ad-hoc signed, so the `xattr` step (or right-click → **Open**) is needed on first launch. Sheer needs **Accessibility** permission and, for live wallpapers such as Sequoia, **Screen Recording**. Stats is signed and notarized and keeps its settings in `~/Library/Preferences/eu.exelban.Stats.plist`.

Sheer release SHA256:
- `Sheer-Transparent-MenuBar.dmg` — `651a991d313022629b7785a8e4280c1b1f1ab8b8ca0a987102565f9303f0d34f`
- `Sheer-Transparent-MenuBar.zip` — `22649439410a07f6e4e6c2facbb851e2e5ce6281b730a710cf607127b9c0d483`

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
- **Three-finger swipe up/down** — smooth volume control. Each event is a small step (max 6% per event) and the whole move is continuous rather than jumping. `SENSITIVITY` in `init.lua` controls how fast it changes (140 = full trackpad height ≈ 140%).
- **Quit on close** — when the last window of a regular app is closed, the app quits after 2.5 s (10 s grace period after launch). Audio apps, password managers, Finder, and menu-bar apps are excluded via `KEEP_RUNNING` in `init.lua`.

### Trackpad settings

- Vertical three-finger swipe is reserved for volume.
- Mission Control and App Exposé are set to **four fingers** so they don't fire at the same time:
  `TrackpadThreeFingerVertSwipeGesture = 0`, `TrackpadFourFingerVertSwipeGesture = 2`.
- Apply the four-finger change in **System Settings → Trackpad → More Gestures** and restart the Dock.
  Writing the `defaults` keys alone may not reach the running gesture engine.
- Hammerspoon needs **Accessibility** and **Input Monitoring** permission for the gesture watcher.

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
