# Panel geometry and backlight

- Status: active
- Date: 2026-12-14

## Context

HyDE syncs the Swaync config and adjusts margins and position on theme changes.
The shipped backlight name was absent on this machine. A short fixed panel
also clipped the bottom actions with a media card and both sliders visible.

## Evidence

At 125% scale a 620 px panel hid the buttons. With 770 px and compact
slider padding, two notifications, a player and both sliders fit above them.
Waybar briefly requested 26 px at reload with a 1 px CSS border.

## Decision

Use a user service drop-in and a mode 0600 runtime copy for Swaync. Refresh
from current upstream settings after Wallbash. Keep the supplied backlight
if available, otherwise accept only a single unambiguous internal device.
Leave external DDC to the brightness popup. Never snapshot the runtime JSON.
Keep Waybar at 24 px with an inset stroke and the existing scoped minimums.

## Validation

Run the lifecycle tests, check private file permissions, inspect both sliders
with a test player in a private D-Bus session and check Waybar on all outputs.
Use real pointer crossing for final manual acceptance after geometry changes.

## Exit criteria

Revisit the drop-in if HyDE adds native device selection and panel sizing
or the upstream service command changes. Restore only the recorded files
and reload the user manager before restarting an active Swaync.
