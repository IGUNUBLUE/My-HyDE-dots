# LAGC palette consistency and scoped rollback

- Status: active
- Date: 2026-12-14

## Context

The four LAGC themes share palette roles across several application formats.
Keep the accepted colors and geometry when syncing these representations.

## Evidence

All 44 RGBA declarations in each Tech theme still used the original colors
after the hexadecimal palettes changed. HyDE's color.set.sh reads both forms.
The live Hyprland colors.conf had D9ECF0 beside rgba(247,252,253,0.95).
Waybar's old active pair measured 3.76:1 in both Tech variants and the
Tech Light performance text measured 3.99:1.

## Decision

Keep the hex entries in theme.dcol authoritative. Regenerate derived settings
with `python tools/sync-themes.py --write` and review the diff. Preserve the
Tech cobalt workspace fill with white text and the existing Tech Light Rofi
selection in rofi.theme. GTK3 and Waybar keep separate font metrics.
Use `./install.sh --palette-only` to refresh an existing overlay without
replacing the user's wallpapers. Reselect the current theme after installing
or restoring to regenerate derived files.

The cursor path used to be disabled by every restore. Record the path unit's
enabled and active states before a live config install. Only replay those
states from a backup containing the watcher record. Older backups lack this
information, so leave the running watcher alone.

## Validation

Keep the browser probes visible. A hidden workspace previously produced
unrelated pixel samples. The dual-monitor run passed 170 checks across
five switches with Chrome, Brave and Firefox.

## Exit criteria

Revisit these mappings if
HyDE changes its Wallbash substitutions, or if new font roles or deliberate
app-specific color exceptions are introduced.
