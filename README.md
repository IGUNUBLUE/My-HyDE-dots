# My HyDE dots

Personal, update-safe overlay for [HyDE](https://github.com/HyDE-Project/HyDE) on Arch Linux.

This repository intentionally stores only user-owned overrides. It does not fork or overwrite HyDE's shared runtime under `~/.local/share/hyde`, `~/.local/share/hypr`, or `~/.local/lib/hyde`.

Codex and other compatible coding agents should follow [`AGENTS.md`](AGENTS.md) when maintaining or applying this overlay. It defines the upstream boundary, safe change workflow, component-specific rules and required validation.

Durable operational decisions and incident mitigations live in [`memory/index.md`](memory/index.md). This repository memory is portable and reviewable; it deliberately excludes chat history, secrets and generated machine state.

## Included

- Hyprland monitor layout, Spanish (Spain) and Latin American keyboard layouts (switch with `Super+Space`), and a fully solid visual layer: opaque windows and surfaces, 10 px squircle corners, theme-tinted shadows, a static 45° LAGC border gradient (no idle 144 Hz loop), fullscreen direct scanout + low-latency render scheduling, cohesive layer animations, and WCAG AA state colors defined per theme.
- UI font pairing: `Inter` Medium (official `inter-font` package) drives GTK/Qt/documents/menus, while `Atkinson Hyperlegible Next` SemiBold stays on the Waybar, with a sharp LCD fontconfig baseline (`hintslight` + `rgba=rgb` + `lcddefault`). The installer fetches the static Next weights from the upstream `googlefonts` repo for the bar; the packaged classic `ttf-atkinson-hyperlegible` stays as the offline fallback family.
- User-owned fontconfig baseline at `~/.config/fontconfig/fonts.conf`, installed and snapshotted by this overlay.
- Icon-bearing Qt menus with persistent Kvantum spacing across theme switches.
- Native `LAGC Tech Dark` and `LAGC Tech Light` themes derived from the lagc-tech midnight/frost/cobalt/cyan/ember palette. They use HyDE's supported theme-switch, Wallbash, Waybar, Kitty and Rofi contracts, and drive Dunst plus Kvantum through the standard Wallbash templates.
- Native `LAGC Calm Dark` and `LAGC Calm Light` warm low-glare themes with static `theme.dcol` palettes (sage/olive accents, WCAG AA state colors) and installer-generated gradient wallpapers.
- A portable VSCodium extension (`igunublue.lagc-themes`) with all four `LAGC` color themes — Calm and Tech, dark and light — installed only through VSCodium's own VSIX CLI.
- Portable `LAGC` themes for the [rhun](https://github.com/vshvedov/rhun) editor — all four Calm/Tech dark/light `.theme` files under `~/.config/rhun/themes/`, palette reused 1:1 from the VSCodium themes and validated before install. A Wallbash `always/` hook makes rhun follow the active HyDE theme live (exact LAGC match, Calm light/dark fallback otherwise) by rewriting the `[ui] theme` key, which rhun hot-reloads.
- Portable `LAGC` themes for the [Herdr desktop app](https://herdr.dev/) (`herdr-app` with `hc`/herdr-core, not the Herdr TUI) — four generated `~/.config/herdr-app/themes/*.json` files whose terminal colors come from the Kitty palettes, plus a Wallbash `always/` hook that makes the app follow the active HyDE theme live.
- Compact solid Waybar layout at 24 pixels with Atkinson Hyperlegible Next at 13 px (13 px font + 9 px icons is the largest combination that still fits under the modules' 26 px minimum at font 14), scoped GTK minimum-size overrides, and mandatory mixed-scale display validation.
- Root filesystem capacity in the sensors pill through Waybar's native `disk` module (`~/.config/waybar/modules/disk.jsonc`; HyDE ships none). It shows the used percentage, toggles to free space on click, lists used/total/free in the tooltip, and turns to the theme's `wb-warn-fg` from 80 % used and `wb-crit-fg` from 90 %.
- `custom/gpuinfo` runs through `~/.local/bin/my-hyde-gpuinfo`, a wrapper around `hyde-shell gpuinfo` that gives the GPU an expansion card icon and rounds temperatures to whole degrees. The CPU uses a chip icon. NVIDIA driver 620 reports `temperature.gpu` with two decimals and HyDE's `gpuinfo.sh` prints it unchanged. The layout keeps a full copy of the shared module definition with only `exec` changed; toggle and reset still call HyDE directly.
- Pinned GPLv3 `Future-cyan` cursor theme at visually accepted logical size 46, with native Hyprcursor plus XCursor fallback, reviewed hotspot corrections, and consistent HyDE/session/GTK defaults. Because Hyprcursor and XCursor sizes do not translate 1:1, GTK/Qt/XWayland clients use `XCURSOR_SIZE=32` (via `environment.d`) while the compositor keeps `HYPRCURSOR_SIZE=46`; a `gtk3-cursor-fix` systemd path unit restores the GTK3 value after each HyDE theme switch, which rewrites `settings.ini` with the compositor size.
- Kitty user configuration with an 11 pt default font and 0.97 background opacity: the only remaining transparency in the profile.
- Solid Rofi launcher (opaque wallpaper-matched background) and Wallbash-generated `hyde-wallbash` themes for btop, OpenCode, Codex and Oh My Pi, all driven by the tracked templates under `~/.config/hyde/wallbash/`. The agent CLI themes are regenerated on every theme, wallpaper and mode switch, track the active palette (Calm or Tech, dark or light), preserve each client's semantic color roles, and are safe when the CLIs are not installed. An `always/` hook also pins `gtk-application-prefer-dark-theme` in `~/.config/gtk-3.0/settings.ini` to the active mode, because HyDE never writes that key — without it, GTK clients like Chromium in "Use GTK" mode stay light on dark themes.
- Temporary Hypridle mitigation that keeps 60-second dimming but disables automatic lock, DPMS-off and suspend while the Hyprlock 0.9.6 input issue is unresolved.
- Closing the laptop lid locks the session (same path as `SUPER + L`) and turns off only the internal `eDP-*` panels; the machine never suspends or hibernates, so work keeps running and external displays stay on. Requires the sudo `system` module, which installs a logind drop-in ignoring the lid. If Hyprlock stops accepting input after opening the lid, switch to a TTY and run `pkill -USR1 hyprlock`.
- Dual-screen brightness popup for the laptop panel and external monitor through DDC/CI.
- Clean Zsh startup without an automatic Fastfetch banner, plus paths for Bun, Volta, PNPM global CLIs, Linuxbrew and Kiro while leaving HyDE in charge of Starship and Oh My Zsh.
- Optional wallpaper restoration from Nextcloud.
- Dolphin for folders/trash and Ark for ZIP files. Installation merges only
  these MIME preferences, preserving browser, editor and other associations;
  it never snapshots the full personal `mimeapps.list`.

## Visual layer

The visual profile is intentionally solid-first because diffuse blur causes eye strain. Windows and every user-owned surface remain fully opaque; shadows and borders preserve depth, and Kitty is the only surface that keeps a small transparency.

- `dotfiles/.config/hypr/hyprland.lua` disables compositor blur and inner glow, keeps `decoration.shadow` tinted from the active theme palette (warm on Calm, midnight on Tech), uses a static 45° border gradient (`borderangle` disabled so the compositor rests at idle instead of redrawing continuously), enables `render.direct_scanout = 2` and `render.new_render_scheduling = true`, and uses `rounding = 10` with `rounding_power = 2.4` (squircle).
- Waybar `bar-bg` and islands render at full opacity, Rofi uses an opaque `main-bg`, and the swaync control center and notification popups are forced to `opacity: 1` from `user-style.css`. Kitty keeps `background_opacity 0.97`.
- Each `waybar.theme` defines per-theme semantic state colors (`wb-ok-fg`, `wb-info-fg`, `wb-warn-fg`, `wb-crit-fg`) chosen to meet WCAG AA (>= 4.5:1) on `main-bg`; the stock Signal Cyan and Cobalt text accents failed that bar on the opposite theme.
- HyDE's shared layer rules enable blur by default, so the user override explicitly disables it for `rofi`, `notifications`, `waybar` and `logout_dialog`. The Waybar layer keeps its 24 px geometry and the same mixed-scale validation requirement.
- Choose animations with `SUPER + SHIFT + Y`. Only Fast has custom window, layer, popup and workspace curves and smaller zoom changes (88% on entry and 92% on exit); `swaync-control-center` slides from the right while Rofi and the brightness popup use a light `popin 95%`. These timings follow `[hyprland.anim] duration_scale` in `config.toml`. The window shadow has a 16 px range and a 4 px vertical offset.
- The personal Rofi `themes/style_3.rasi` imports HyDE's installed layout. It keeps the sidebar and seven results, with a visible search field above the list. The clipboard and selector extend their respective upstream layouts. The search icon aligns with the application icons and the count shows when filtering leaves zero results.
- Waybar uses 10 px horizontal padding on each group, uniform workspace hit boxes and tabular digits for the clock and metrics. Calendar headers inherit the theme foreground and today is underlined. An inset outline avoids adding height to the bar during reloads. Swaync uses 48 px notification icons and separates timestamps from titles by weight and size. Kitty uses 12 pt vertical and 14 pt horizontal padding, with the same 14 pt inset for Powerline tabs.

Companion selectors ship with HyDE and are deliberately not tracked here, because they are per-machine state:

```bash
hyde-shell animations --select   # SUPER + SHIFT + Y
hyde-shell hyprlock --select     # SUPER + SHIFT + U
hyde-shell shaders --select      # screen shader: vibrance, wallbash, custom
hyde-shell theme.import --select # gallery themes with GTK, icon and font assets
```

Notes for later changes:

- The Hyprland wiki documents the `latest git` branch. This machine runs 0.57.2; verify any option with `hyprctl getoption` before trusting a snippet.
- With the Lua parser `hyprctl keyword` no longer works (`keyword can't work with non-legacy parsers. Use eval`). Preview a change with `hyprctl eval 'hl.config({...})'` and revert with `hyde-shell -r`.

## Fresh installation

1. Install minimal Arch Linux with working networking and a normal user with
   `sudo` access. Install official HyDE using its
   [installation instructions](https://hydeproject.pages.dev/en/getting-started/installation/)
   and choose Zsh if you want this overlay's shell preferences.
2. Reboot after HyDE finishes, select the HyDE/Hyprland session, and open a
   terminal inside that desktop. Run this overlay as your normal user; it asks
   for `sudo` only for packages and the logind drop-in.
3. Restore Nextcloud wallpapers if desired. LAGC Tech includes its default
   wallpapers in this checkout. LAGC Calm downloads its public photos when
   available and generates gradients offline.
4. Clone over HTTPS and apply this overlay; no SSH key is needed:

```bash
git clone https://github.com/IGUNUBLUE/My-HyDE-dots.git
cd My-HyDE-dots
./install.sh --dry-run
./install.sh
```

The full installer checks that Hyprland is reachable before installing packages
or changing targets. The `config` module requires `swaync`, which is included in
`packages.arch` along with the XSettings daemon `xsettingsd`; when using
`--skip-packages`, install both first. HyDE's default
Dunst startup is disabled by this profile, and Swaync is started by its user
service. File-only installation from a TTY is available explicitly:

```bash
./install.sh --only packages,cursor,config,themes,system
# After logging in to HyDE, rerun the full installer to apply the configuration.
./install.sh
```

After the first installation, log out and back in so applications inherit the
cursor environment. The installer preserves the active HyDE theme. Select a
LAGC theme explicitly, for example `hydectl theme set "LAGC Calm Dark"`. Check
`hyprctl configerrors`, the bar on every output, its brightness right-click popup
and cursor clicks before accepting the desktop. Run `tests/live-theme.sh` for the
theme-cycle checks; it temporarily changes themes and opens throwaway browsers.
Keep the existing manual lock/unlock acceptance requirement in `memory/index.md`.

This is a settings overlay, not a backup of all installed applications. Install
Nextcloud, Bun, Volta, PNPM, OMP, editors and other development tools separately;
the Zsh paths do not install their binaries. VSCodium themes are installed when
`codium` is available. For Herdr desktop, start the app once and rerun
`./install.sh --herdr-app-theme-only`; its themes are skipped until its own config
directory exists. No browser profiles, saved network credentials or documents
are restored by this repository.

Run interactively on a terminal and the installer shows a guided flow — module picker (full, themes-only, cursor-only, or custom), a pacman confirmation, one up-front `sudo` prompt kept alive while steps run, a spinner per step, and a closing summary with the backup path. It bootstraps `gum` (official Arch package) for the UI when missing. Non-interactive runs — piped input, `--yes`, `--dry-run`, or no `gum` — print plain output and accept defaults, so CI and scripts are unaffected. Modules can also be selected explicitly with `--only packages,cursor,config,themes,system,apply`; `system` is the only module that writes outside `$HOME` (the logind lid drop-in, behind `sudo`, backed up and restored through a fixed allowlist); every step logs to `~/.local/state/my-hyde-dots/install-<timestamp>.log`.

## Official HyDE integration

The overlay stays within HyDE's documented user-owned extension points. It does not patch the shared runtime, generated Waybar files, or theme output in place.

Use `./install.sh --mime-only` to apply only the Dolphin/Ark associations from
`dotfiles/.config/hyde/mime-defaults.ini`. The existing `~/.config/mimeapps.list`
is backed up before merging; `./restore.sh <backup-directory>` restores that
file from the recorded backup. Other associations and comments are preserved.

For updates on this Swaync profile, inspect the current official installer first:
the full restore at HyDE `fa2fd57a` also installs Dunst, and its `--test` mode
still runs migrations. The [2026-10-21 update record](memory/decisions/2026-10-21-hyde-update-swaync.md)
documents the official granular deployment used to preserve Swaync, the backup
and rollback boundaries, and the live validation. Reapply this overlay after
updating upstream and run `tests/live-theme.sh` before accepting the result.

| Customization | Supported HyDE location |
| --- | --- |
| Main preferences and cursor | `~/.config/hyde/config.toml` with the upstream schema |
| Hyprland Lua overrides | `~/.config/hypr/hyprland.lua` |
| Hypridle safety policy | `~/.config/hypr/hypridle.conf` |
| Lid close without suspend (system, sudo) | `/etc/systemd/logind.conf.d/10-my-hyde-lid.conf` |
| Waybar layout, module and CSS | `~/.config/waybar/layouts/`, `modules/`, and `user-style.css` |
| Swaync notification CSS | `~/.config/swaync/user-style.css` |
| Wlogout power menu style | `~/.config/wlogout/style_1.css` |
| Themes and wallpapers | `~/.config/hyde/themes/<theme>/` with `wallpapers/` and `wall.set` |
| Wallbash templates and callbacks | `~/.config/hyde/wallbash/always/` and `scripts/` |
| Shell and terminal overrides | `~/.config/zsh/user.zsh` and `~/.config/kitty/kitty.conf` |
| Satty image preview | `~/.config/satty/config.toml` |

HyDE continues to own `~/.local/share/hyde`, `~/.local/share/hypr`, `~/.local/share/waybar`, `~/.local/lib/hyde`, and Waybar's generated `config.jsonc`, `style.css`, and `theme.css`.

The installer uses official/configured Arch packages, backs up every replaced file or symlink-rich managed tree, installs the pinned user-owned cursor payload, prepares the user Kvantum template from installed HyDE, and selects the custom Waybar layout through HyDE's own commands.

To use another wallpaper:

```bash
MY_HYDE_WALLPAPER=/absolute/path/image.png ./install.sh
```

## Herdr contrast and Radar

Herdr's `terminal` theme follows Mira/Kitty's ANSI colors. Its light/dark
custom color tables require `theme.auto_switch = true` in Herdr 0.9.5. Radar
1.3.14's appearance synchronizer forces that flag off, making light-mode
selected tabs/buttons hard to read. Keep Herdr's native switching enabled and
set the external plugin's documented `follow_appearance = false` preference.
Radar's sidebar, tab-bar and agent indicators remain enabled; no plugin source
is patched and no Mira or Herdr process is restarted.

```bash
./install.sh --herdr-theme-only
```

Normal config installation also merges these optional settings when Herdr is
installed. Only the declared preferences in `dotfiles/.config/hyde/herdr-*.toml`
are applied. Existing keys, plugin configuration, file permissions and private
session state are preserved. Both files are prepared/validated before writing,
backed up in the overlay manifest and reloaded through `herdr server reload-config`.
`restore.sh` restores only recorded paths; `update-snapshot.sh` extracts only the
declared preferences, never the whole Herdr config. With no running server,
settings apply on the next start. See the [contrast decision](memory/decisions/2026-10-22-herdr-radar-contrast.md).

## Network GUI

[networkmanager-dmenu](https://github.com/firecat53/networkmanager-dmenu) opens
an independent Rofi menu from the persistent Waybar network icon or the **Redes**
application entry. Wi-Fi networks retain upstream signal-strength order;
Rofi sorting is disabled. Type to filter, scroll through results, or rescan.
The menu closes after use, avoiding nmrs's empty persistent window title.
NetworkManager continues managing connections and saved passwords.

```bash
./install.sh --network-only
```

The full installer makes the same change. `networkmanager-dmenu`, `rofi` and
`networkmanager` come from official Arch packages; no AUR build is needed.
Only after the replacement passes its version check and configuration installs,
the installer simulates each removal and removes only `network-manager-applet`
and/or `nmrs` with nonrecursive `pacman -R`. Any wider plan is rejected.
NetworkManager, profiles, keyrings and `nm-connection-editor` remain untouched.
`--skip-packages` skips installation/removal and requires a working replacement;
`--dry-run` never installs or removes packages.

HyDE lists nm-applet as a core package. This owner-requested replacement keeps
both startup overrides: the user Lua setting and the `Hidden=true` XDG autostart
entry. Reapply the overlay if a HyDE update reinstalls the applet.
The single `custom/network-status` module reads active Wi-Fi/Ethernet links
through libnm. It prefers the connected Wi-Fi SSID for the label, falling back
to the Ethernet profile name or a disconnected icon. VPN/dummy interfaces cannot
hide the physical Wi-Fi name. Active `wireguard`, plugin `vpn` and `tun` connections
(never dummy killswitch or bridge links) add a shield glyph before the name, the
`vpn` CSS class and one `VPN:` tooltip line each; the marker is placed first so the
22-character cap clips the SSID instead of the VPN state. Its label is capped at 22 characters including the
icon, with end ellipsis; the tooltip keeps full connection names, signal/IP
details and the primary connection. Names are escaped as text. It performs no
network changes, and uses the already required python-gobject/libnm stack.
Height stays 24 pixels and clicking opens the same network menu.

The standalone `~/.config/rofi/network.rasi` imports HyDE's `theme.rasi` colors,
so all four LAGC themes follow the existing Wallbash pipeline on the next open.
It runs with `-no-config`, keeping its layout separate from the normal app/window
launcher. Password entry is masked. A file lock prevents duplicate network menus
without killing other Rofi dialogs. No launcher TOML keys or shared HyDE files change.
The former nmrs hook, palettes and desktop override are backed up and removed
by exact overlay paths; unrelated nmrs preferences stay private and untouched.

LAGC uses Tela blue/green `-light` and `-dark` variants to keep tray glyphs legible.
Fonts, icon sizes and bar height are unchanged.

The focused installer records every replaced/removed file. To roll back, reinstall
the frontend listed in the private `.network-package-state` record, then run
`./restore.sh <backup-directory>`. The current machine's nmrs archive is cached
under `~/.cache/my-hyde-dots/packages/`; fresh machines can use an AUR helper.
For nm-applet use `sudo pacman -S --needed network-manager-applet` and log in again.
Restore only affects recorded paths and never automatically reverses package
transactions. Private network profiles/passwords must never enter snapshots.

See the [current network menu decision](memory/decisions/2026-10-22-networkmanager-dmenu.md)
and [earlier nmrs incident](memory/decisions/2026-10-21-nmrs-network-gui.md).

## Satty text clarity

Satty opens images at 100% with `[general] input-scale = 1.0`, avoiding the
filtered preview produced by fitting an image into the available window. Large
captures may extend beyond the window: drag with the middle mouse button to pan,
or use `Ctrl+wheel` to change zoom. This affects the preview only. Satty already
exports PNG at the input image's resolution; it cannot recover detail missing
from the source or prevent another application from compressing a shared image.

The option is documented in the [Satty 0.22.0 configuration](https://github.com/Satty-org/Satty/blob/v0.22.0/README.md#configuration-file).
Its [renderer](https://github.com/Satty-org/Satty/blob/v0.22.0/src/femtovg_area/imp.rs)
uses the explicit input scale for the preview and renders exports at native
resolution. Live tests on the installed grim 1.5.0 found correct native dimensions
on both scale-1 and scale-1.25 outputs, so the overlay leaves HyDE's capture
commands and keybindings unchanged.

Install just this preference, backing up any existing file, then reopen Satty:

```bash
./install.sh --satty-only
```

No desktop reload is needed. The normal `config` module also installs this file,
and `update-snapshot.sh` captures it. `restore.sh <backup-directory>` restores the
previous file or removes it if the installation created it, using the existing
backup manifest. The `satty` package is available in Arch's official `extra`
repository; the focused installer skips packages, as the other focused modes do.

## LAGC Tech themes

![LAGC Tech Dark](assets/previews/lagc-tech-dark.png)
![LAGC Tech Light](assets/previews/lagc-tech-light.png)

LAGC Tech Dark ships with a starry view of Reflection Lake in California.
LAGC Tech Light ships with a daylight photograph of Lake Tekapo in New Zealand.
The installer copies both bundled JPEGs into the respective theme wallpaper
directories, updates each `wall.set`, and builds HyDE's previews. The Tech
wallpapers install offline. See the [image credits](assets/wallpapers/README.md).

Run `./install.sh --only themes,apply` from HyDE to install the defaults and
refresh the active LAGC theme. To use a personal photo, pass
`MY_HYDE_WALLPAPER`. The installer creates a tinted copy for each Tech theme:

```bash
MY_HYDE_WALLPAPER=/absolute/path/image.png ./install.sh --only themes,apply
```

Open HyDE's official selector or switch directly:

```bash
hydectl theme select
hydectl theme set "LAGC Tech Dark"
hydectl theme set "LAGC Tech Light"
```

Both themes render GTK3/GTK4 apps through the Wallbash-generated `Wallbash-Gtk` theme and use the matching `Tela-circle-blue-light`/`Tela-circle-blue-dark` icons, so app interiors follow the active palette exactly. The palette itself is an eye-comfort refresh of the original neon set: a uniform HSL transform desaturates accents ~28% and clamps extreme lightness while preserving the navy/cyan/cobalt identity. HyDE's standard Wallbash pipeline applies the palette to Swaync and Kvantum; no shared HyDE runtime files are overwritten. A user-owned Wallbash post-render callback keeps the Light theme's Rofi window-switcher selection on the existing Signal Cyan accent declared in `rofi.theme` after the shared opaque-Rofi template runs, without changing Kvantum's highlight and link roles.

## LAGC Calm themes

![LAGC Calm Dark](assets/previews/lagc-calm-dark.png)
![LAGC Calm Light](assets/previews/lagc-calm-light.png)

`LAGC Calm Dark` and `LAGC Calm Light` are a warm low-glare pair designed for eye comfort: charcoal `#2B2522`/parchment `#E9DFCE` with a sage `#A9C080` accent on dark, and sepia paper `#F4EEE2`/ink `#3A342C` with a deep olive `#5C7040` accent on light. Both ship a `theme.dcol` static Wallbash palette, so `colors.conf`, Waybar, Rofi, Swaync, Kvantum and Kitty always render the same palette instead of deriving colors from the wallpaper (the default HyDE behavior for themes without `theme.dcol`, which makes a switch look partially applied).

Both variants use `Wallbash-Gtk` for GTK3/GTK4 apps and `Tela-circle-green` icons, matching the sage/olive accent family. `install.sh` downloads each Calm wallpaper from Wallhaven (dark: `7jwx8v`, a misty golden forest path originally from Flickr user peste76; light: `ly8xwr`, a foggy morning garden originally from Unsplash photo `m1Jnyio2pUs`). These photos stay outside Git, and the installer generates deterministic ImageMagick gradients when offline. All interactive and state colors meet WCAG AA on their surfaces.

```bash
hydectl theme set "LAGC Calm Dark"
hydectl theme set "LAGC Calm Light"
```

## Browsers and GTK apps

Every switch reaches browsers through two channels. Web pages follow `prefers-color-scheme`, which HyDE publishes as `color-scheme` in gsettings and the xdg-desktop-portal. Browser chrome follows the GTK theme only in Chrome/Brave profiles set to **Appearance → Use GTK** and in Firefox's default theme; a Chrome profile with a custom colour or "Classic" theme keeps its own colours by design.

Wallbash rewrites `Wallbash-Gtk`'s css in place, so the theme name never changes and running GTK clients — GTK-mode browsers included — kept the previous palette on a dark→dark or light→light switch (Firefox could lag one switch behind). The `always/gtk-dark-mode.dcol` hook therefore pins `gtk-application-prefer-dark-theme`, waits until the background `gtk-dark.css` copies match `gtk.css`, and re-emits `gtk-theme` on every switch so every GTK client reloads the finished theme. The re-emit goes through `Wallbash-Gtk-reload`, a symlink alias the hook keeps in `~/.local/share/themes`, because Firefox sometimes stops at the first of two quick theme-name changes; stopping on the alias still shows the right palette.

HyDE reloads Waybar with `SIGUSR2` on every switch, and Waybar 0.15 can hang when two reloads overlap: the process stays alive but the bar disappears from every monitor. The `always/waybar-guard.dcol` hook watches the bars for 15 s after each switch and restarts `hyde-Hyprland-bar.service` once if a monitor has been without a bar for 4 s. Rapid switches share one guard, and a Waybar you stopped yourself is left alone.

## Maintaining palettes and fonts

Edit the 44 hexadecimal entries in each LAGC `theme.dcol`. Run
`python tools/sync-themes.py --write` and review the diff. The generator
rebuilds the matching RGBA values with Wallbash's alpha placeholder and
syncs shared background, foreground and selection roles in Kitty, Waybar
and Rofi. Tech Dark keeps cobalt workspaces and cyan terminal tabs.
Tech Light's Rofi selection comes from its own `rofi.theme` so it can stay
cyan independently of the cobalt highlight used by other apps.

The same command propagates the `[desktop.ui]` font family and sizes in
`config.toml.in` to the document, Qt and notification settings. GTK3 shares
the family at its own 10 pt size. Waybar keeps Atkinson at 13 px.
Without `--write` the command checks for drift and leaves all files alone.

On an existing installation, use `./install.sh --palette-only` for palette
files and the Rofi callback. It skips wallpapers, fonts, packages and editor
integrations. Reselect the active theme to regenerate live colors. For a
rollback run `./restore.sh <backup-directory>` and reselect the theme.
Config installs with live application record the previous cursor watcher's
enabled and active states when available. Restoring a palette backup leaves
the watcher and cursor environment alone.

## Tests

Run `./tools/setup-privacy.sh` once per development clone on Linux x86_64 or
aarch64. It checks the SHA-256 of Gitleaks 8.30.1, stores the binary in Git's
private directory and sets the local `core.hooksPath` to `.githooks`. Review
changes to that directory before pulling from an unfamiliar source. To disable
the hook, run `git config --local --unset core.hooksPath`. Desktop installation
does not install development tools.

The pre-commit hook checks staged files for private paths, network details,
credential files and hardware identifiers, then scans the staged diff with
Gitleaks. Run `git hook run pre-commit` to check manually. The privacy checks
report locations and categories without printing matched lines. GitHub Actions
also scans the checked-out tree and its Git history for secrets on pushes and
pull requests. CI runs after publication. Revoke any exposed credential promptly.

`./check.sh` runs the static and sandboxed suites:

- `tests/lifecycle.py` — runs the real install/restore commands in an isolated
  HOME with fake package/desktop commands: Swaync dependency installation and
  early refusal, unavailable sessions, file-only/dry-run behavior, bundled Tech
  wallpapers, custom photo rendering, offline wallpaper rollback and regular
  or dangling symlink restoration. These checks do not replace a graphical VM
  acceptance test.
- `tools/sync-themes.py` checks all 176 hex/RGBA pairs, shared colors and fonts.
- `tests/theme-contract.py` checks a minimum 4.5:1 contrast for Waybar text and states and Rofi text and selections. It verifies that every LAGC theme agrees across `hypr.theme` (`$COLOR_SCHEME` vs `dcol_mode`, `$GTK_THEME`, cursor, icons), `theme.dcol`, Kitty, Waybar, Rofi and its rhun theme.
- `tests/visual-regression.py` checks desktop geometry, clock styles, sensor icons, GPU status handling, title matching and launcher alignment. For raster checks run `python tests/visual-regression.py <capture-directory>`. Supply native PNGs named `despues-{TechLight,TechDark,CalmLight,CalmDark}-{100,125}-{rofi,bar}.png`. Use a centered 740 × 660 logical pixel crop with the center 6 px below the screen midpoint for style 3, default font, history disabled and seven results. Capture 440 × 30 from the output's upper left for Waybar. Keep captures outside the repository.
- `tests/hooks.py` — runs the Wallbash hook scripts in a throwaway XDG tree with fake `gsettings`/`fc-match`/`hyprctl`/`systemctl`: GTK refresh on same-mode and mode-flip switches, waiting for `gtk-dark.css`, rhun theme/font following, Herdr app theme following (including the in-app pick sync), the Waybar guard (restart after lost bars, tolerance of normal reload gaps, one restart at most, no action on a stopped Waybar), idempotence and preservation of foreign config keys.

`tests/live-theme.sh` is the end-to-end check for a running session. It cycles the LAGC themes with `hydectl theme set` and asserts gsettings, the portal, GTK3/libadwaita client state, `settings.ini`, xsettingsd, `Wallbash-Gtk`, Kitty, Waybar (colours and a bar on every monitor), Rofi, Qt and rhun, and it keeps Chrome, Brave (GTK mode) and Firefox open with throwaway profiles to verify both page colour scheme and toolbar palette after every switch. Keep the browser workspace visible during pixel sampling. The test checks all 44 rendered Wallbash pairs per switch and restores the theme that was active before the run. Run it after any change to themes, hooks or the HyDE version:

```bash
tests/live-theme.sh
SEQ="LAGC Calm Dark|LAGC Tech Dark" BROWSERS="firefox" tests/live-theme.sh
```

## Future-cyan cursor

The default cursor is the GPLv3 [Future-cyan](https://www.gnome-look.org/p/1465392) theme from [Future-cursors](https://github.com/yeyushengfan258/Future-cursors), pinned to commit `587c14d2f5bd2dc34095a4efbb1a729eb72a1d36`. That upstream revision explicitly improves hotspot consistency. The reviewed compiled XCursor payload, license and provenance are tracked under `dotfiles/.local/share/icons/Future-cursors/`; installation does not download or execute third-party code.

For native compositor support, the overlay also pins the GPLv3 [Future Cyan Hyprcursor port](https://gitlab.com/Pummelfisch/future-cyan-hyprcursor) at `cf4126d17f4520aceb688d8a60daca4a1f0b9e80`. Its reviewed SVG working source lives under `cursor-sources/Future-cyan-hyprcursor/` and is compiled locally with `hyprcursor-util` during installation. The overlay uses one `Future-cursors` identifier for both formats and adjusts the native arrow and link-pointer hotspots to the corrected original ratios.

HyDE and native Hyprcursor select `Future-cursors` at the visually accepted logical size 46, while the login environment, GSettings and XCursor clients use the visually equivalent size 32 — Hyprcursor and XCursor sizes are not 1:1, and equal values render GTK/Qt cursors roughly 1.4x larger. On the mixed-scale outputs, 36 was too small while 48 appeared oversized and blurred on the scale-1.0 external monitor. Existing applications can retain their inherited cursor environment, so log out and back in after the first installation before judging every GTK/XWayland client. Hotspot acceptance still requires clicking small targets and checking arrow, link, text and resize shapes on both monitors.

Reference: [HyDE main configuration](https://hydeproject.pages.dev/en/configuring/config_toml/) and [HyDE cursor guidance](https://github.com/HyDE-Project/HyDE/discussions/624).

## VSCodium themes

The overlay also includes a VS Code-compatible extension containing four selectable themes — `LAGC Calm Dark`/`Light` (charcoal-brown, parchment, sage) and `LAGC Tech Dark`/`Light` (deep navy, softened cyan/blue accents with reduced glare). It does not copy files into VSCodium's extension directory. Instead, the installer builds a temporary VSIX from `dotfiles/.local/share/vscodium/themes/lagc-themes/` and passes it to VSCodium's supported CLI:

```bash
./install.sh --vscodium-theme-only
```

The normal `./install.sh` flow installs or updates the same extension whenever the `codium` CLI is available. VSCodium also **follows the active HyDE theme**: on every switch (`Super+Shift+T`) the `always/vscodium-theme.dcol` hook sets `workbench.colorTheme` to the matching LAGC theme and both `workbench.preferredDarkColorTheme`/`preferredLightColorTheme` to its family (needed because `window.autoDetectColorScheme` makes VSCodium ignore `colorTheme`); non-LAGC HyDE themes fall back to LAGC Calm by light/dark mode. VSCodium applies the change live. Only those three keys in `~/.config/VSCodium/User/settings.json` are rewritten; comments and other settings are kept and an unparseable file is left alone. In VSCodium, use **Preferences: Color Theme** (`Ctrl+K`, then `Ctrl+T`) and select `LAGC Calm Dark` or `LAGC Calm Light`. To remove only this overlay-owned extension:

```bash
./restore.sh --vscodium-theme-only
```

## Herdr desktop app themes

The Herdr desktop app (`herdr-app`, which runs its terminals in herdr-core/`hc`) keeps its look as plain files in `~/.config/herdr-app/`. It loads themes from `themes/<name>.json` and the active one from `"theme"` in `settings.json`, and applies edits live. This is a different program from the Herdr TUI configured in [Herdr contrast and Radar](#herdr-contrast-and-radar); they share nothing.

The overlay tracks four themes, `lagc-{calm,tech}-{dark,light}.json`, under `dotfiles/.config/herdr-app/themes/`. They are **generated** by `tools/herdr-app-themes.py` from the tracked Kitty palette (background, foreground, selection, cursor and the 16 ANSI colors) and the matching rhun theme (accent, border, hover, muted and the working/blocked/done states), so a Herdr pane matches a Kitty window exactly. `--check` validates hex values, light/dark kind, 7:1 foreground contrast and 4.5:1 text on the accent, and fails when a tracked file is stale; `--write` regenerates them. `./check.sh` runs the check.

The app **follows the active HyDE theme**: switching themes (`Super+Shift+T`) runs `always/herdr-app-theme.dcol` + `my-hyde-herdr-app-theme.sh`, which sets only the `theme` key of `settings.json` (atomic write, other settings preserved, no write when unchanged, an unparseable file is left alone). The four LAGC themes map 1:1; any other HyDE theme falls back to LAGC Calm by light/dark mode. The name is a single string rather than a `{light, dark}` pair, so the result does not depend on the system appearance reaching the app.

Caveat: a theme chosen with the app's own picker (or `herdr-app do app.theme`) is stored in `layouts/.state/<layout>.json` and outranks `settings.json`. If such a pick exists and the app is running, the hook pushes the same family through `app.theme` for both halves so the pick cannot freeze the look; it never creates a pick itself. Do not test with `app.theme`: it leaves a pick in memory that only `layout.reset` clears. A window on a hidden workspace is not redrawn, so `herdr-app shot` returns a stale frame until the workspace is shown.

```bash
./install.sh --herdr-app-theme-only   # themes + hook; skipped until the app has created ~/.config/herdr-app
./restore.sh --herdr-app-theme-only   # removes only overlay-owned files; settings.json stays
```

## rhun editor themes

[rhun](https://github.com/vshvedov/rhun) is a small, fast code editor that loads user themes from `~/.config/rhun/themes/*.theme`. The overlay ships the same four LAGC themes for it — `LAGC Calm Dark`/`Light` and `LAGC Tech Dark`/`Light` — as plain `.theme` files tracked under `dotfiles/.config/rhun/themes/`, with the palette reused verbatim from the VSCodium themes so rhun matches the rest of the family. Each file defines rhun's full set of UI slots, syntax classes, the 16 `[terminal]` ANSI colors and the `git_*` gutter colors, so nothing is left to rhun's `bg`/`fg`/`accent` fallback.

rhun **follows the active HyDE theme**: switching themes (`Super+Shift+T`) runs a Wallbash `always/` hook (`rhun-theme.dcol` + `my-hyde-rhun-theme.sh`) that rewrites only the `theme` key under `[ui]` in `~/.config/rhun/config`. rhun watches that file and hot-reloads the theme live, no restart needed. The four LAGC themes map 1:1 to their rhun slugs; any other HyDE theme falls back to the LAGC Calm pair by light/dark mode, so rhun never lands on the wrong side of light/dark. The hook preserves every other key in rhun's config and is a no-op when nothing changed.

The same hook replaces rhun's narrow built-in Iosevka with the HyDE font families: `[ui] font` gets the HyDE UI family (`Inter`) and `[editor] font` the monospace family (`CaskaydiaCove Nerd Font Mono`), both in their **SemiBold** face. rhun rasterizes without hinting, so the 1 px stems of Regular/Medium faces smear over two grey pixels and read as blurry; the heavier face stays crisp. `MY_HYDE_RHUN_FONT_WEIGHT` picks another weight, and a family without that face falls back to its named face. It reads a theme's own `$FONT`/`$MONOSPACE_FONT` from `hypr.theme` first and falls back to `[desktop.ui] font`/`monospace_font` in `config.toml`, so changing the HyDE font also changes rhun. rhun takes a path to a TrueType file and reads only the first face of a `.ttc`, so the hook resolves each family with fontconfig, accepts only glyf (TrueType) faces, and copies a face that is not first in its collection (Inter Medium is face 10 of `Inter.ttc`) to `~/.config/rhun/fonts/`. rhun loads fonts only at startup or from its Settings page, so a font change appears the next time rhun starts; colors change immediately. Font sizes stay rhun's own.

The normal `./install.sh` flow validates and copies these themes, installs the follow hook and renders it once so rhun matches the current theme immediately. To install or refresh only the rhun integration (themes plus hook):

```bash
./install.sh --rhun-theme-only
```

Afterwards just switch HyDE themes and rhun follows; a theme picked by hand in rhun (`Ctrl+K`) lasts until the next HyDE theme switch. Key names come from rhun's own slot table, and `tools/validate-rhun-themes.py` rejects any key rhun would silently ignore. rhun itself is not an Arch package, so the overlay installs only the themes and hook, not the editor. To remove the overlay-owned themes, extracted fonts, hook and marker (rhun's own `config` stays; rhun falls back to its default theme and built-in font if they are gone):

```bash
./restore.sh --rhun-theme-only
```

## Restore the previous configuration

```bash
./restore.sh
```

Pass a specific directory under `~/.local/state/my-hyde-dots/backups/` to restore an older snapshot.

Recorded symbolic links, including dangling links, are restored as links rather
than copied through their referents. Generated fallback wallpapers are included
in rollback. Packages, service enablement and unrecorded application state are
not rolled back. Network frontend package restoration is a separate manual step.
If the backup predates this Swaync profile and restores stock Dunst settings,
stop/disable Swaync separately before logging back in. Its package stays installed.

## Capture later changes

```bash
./update-snapshot.sh
./check.sh
git diff
git add .
git commit -m "Update HyDE preferences"
git push
```

Always review the diff before committing. Histories, caches, credentials, KWallet, browser profiles and generated HyDE state are deliberately excluded.

## Repository memory

Before changing a component, read `memory/index.md` and its relevant active entries. Create new memories from `memory/template.md`; resolve rather than delete old decisions so future installations retain the reason behind important safeguards.

## Hardware detection

The overlay tracks no machine-specific identifiers — no monitor descriptions, serial numbers, DDC/CI model names or fixed positions:

- `hyprland.lua` applies scale `1.25` to internal panels matched by the generic `eDP-*` kernel connector names and places any other output to the right at native scale (`auto-right`).
- `hyde-brightness-panel` drives the internal panel through `brightnessctl` and picks the first non-eDP display reported by `ddcutil detect` for DDC/CI brightness.

If a different internal panel needs another scale, edit the loop in `dotfiles/.config/hypr/hyprland.lua`; on setups with several external monitors, the first non-eDP DDC/CI display wins.

## Upstream conventions followed

- `~/.config/hypr/hyprland.lua` is HyDE's preserved Lua override.
- `~/.config/hypr/hypridle.conf` is HyDE's preserved idle override; automatic locking must be restored only after a controlled lock/unlock test succeeds.
- `~/.config/hyde/config.toml` is HyDE's preserved user configuration.
- `~/.config/fontconfig/fonts.conf` is the user-owned font rendering baseline; system `/etc/fonts` presets stay untouched.
- Custom Waybar layouts and modules live under `~/.config/waybar/`.
- `~/.config/kitty/kitty.conf` is the preserved Kitty override; HyDE remains responsible for `hyde.conf` and `theme.conf`.
- `~/.config/zsh/user.zsh` is the preserved Zsh customization point.
- `~/.config/wlogout/style_1.css` is the envsubst template consumed by `logoutlaunch.sh` for the default `WLOGOUT_STYLE=1`. The grid draws one soft shadow around the row. Icons scale from 20% to 30% on focus and 40% on hover while button bounds stay fixed. Selection uses the theme’s `wb-hvr-bg`/`wb-hvr-fg` colors. HyDE continues to own `layout_*`, `icons/` and the launcher script.
- `~/.config/swaync/user-style.css` is swaync's preserved user stylesheet, imported after the generated `theme.css`. The overlay uses it to re-map the hardcoded white `text-color`/`--text-color` onto the active theme's own notification text color, keeping notification popups and the control center readable on light themes. HyDE continues to own `style.css`, `theme.css` and `config.json`.
- A user drop-in launches Swaync through `my-hyde-swaync`. It reads the installed config at startup and after Wallbash updates, and uses a private copy in the session runtime directory. The panel requests 770 logical pixels. An existing valid backlight is preferred. A sole detected device is used as fallback. Zero or ambiguous candidates hide that widget. External DDC brightness stays in the Waybar popup. The launcher falls back to stock Swaync if it cannot prepare the copy.
- The optional GTK3 stylesheet supplies the same menu insets and minimum scroll thumb length as Kvantum. The installer preserves a different existing stylesheet or symlink. GTK4 remains managed by Wallbash.
- `~/.config/hyde/wallbash/` is HyDE's documented user template directory and takes precedence over the shared templates that ship with HyDE. Only the overlay's own templates are tracked: `always/rofi-frosted.dcol`, `always/btop.dcol`, `always/dunst.dcol`, `always/opencode.dcol`, `always/codex.dcol`, `always/gtk-dark-mode.dcol`, `always/omp.dcol` and their `scripts/` selectors.
- Agent CLI theming writes only each client's documented custom theme directory: `~/.config/opencode/themes/hyde-wallbash.json` (selected via `theme.name` in `cli.json`, or the legacy `tui.json`/`opencode.json` string), `~/.codex/themes/hyde-wallbash.tmTheme` (selected via `[tui] theme` in `config.toml`) and `${PI_CODING_AGENT_DIR:-~/.omp/agent}/themes/hyde-wallbash.json` (selected via `theme.dark`/`theme.light` in `config.yml`, both slots pinned to the same file because Wallbash only knows the active palette). The selector scripts rewrite only the theme key and preserve every other setting; OpenCode TUI instances reload on `SIGUSR2`, Codex applies the theme on its next launch, and Oh My Pi watches the active custom theme file and hot-reloads it in running sessions.
- Kvantum menu preferences live in `~/.config/hyde/qt-menu.ini`. The Wallbash callback merges menu keys into the generated theme.
- Shared files managed by HyDE remain untouched.

## Qt menu preferences

Run `./install.sh --qt-menu-only --skip-packages` to apply only the menu settings. New Qt windows use the current theme with your persistent menu preferences. GTK and browser-owned menus are outside this customization. Shadow shape remains defined by the active theme SVG. The old Material Sakura Polished copy may remain locally for rollback but is no longer needed.

The template and callback are recorded in the normal backup manifest. After `./restore.sh`, reselect your current theme to regenerate Kvantum with the restored template. No wallpaper or generated Kvantum configuration is stored in Git.

Reference: [HyDE Wallbash templates and post-processing](https://github.com/HyDE-Project/HyDE/blob/master/Configs/.config/hyde/wallbash/README.md).

### T3 Code

The four T3 themes derive their canvas, accent, sidebar, code and terminal
colors from the matching VSCodium palettes. Regenerate them with
`python tools/t3-themes.py --write` after editing those palettes. The theme
contract checks text contrast for conversation, navigation, search and terminal
states. CSS outlines code blocks. The composer keeps its native focus and corners.

The themes module installs four LAGC environment themes (Calm and Tech, light and dark) into `~/.t3/userdata/themes/`. To install only these themes, run `./install.sh --t3-theme-only`; the normal backup can be restored with `./restore.sh <backup-directory>`. Restoring files does not undo the T3 environment default; use `~/.t3/bin/t3 theme clear` or set another theme if needed. Choose a theme under Settings → Appearance. The Wallbash hook selects the matching T3 Code theme on a HyDE theme switch; other HyDE themes use Calm in the current light/dark mode. A manual T3 selection lasts until the next Wallbash update. The [T3 Code appearance documentation](https://github.com/pingdotgg/t3code/blob/main/docs/user/appearance.md) explains environment themes and their scope.
