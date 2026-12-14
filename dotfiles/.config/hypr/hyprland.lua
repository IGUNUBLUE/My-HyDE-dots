-- Hyprland loads this file when it is started without a config, and it prefers
-- it over hyprland.conf. HyDE loads it too, last, as the override layer below.
-- The block keeps the two apart: hyde.lua sets `hyde` on its first line, so it
-- runs only when this file is the entry point and HyDE has not been loaded.
-- Removing it leaves a session with a cursor and nothing else.
if not hyde then
	local share = os.getenv("XDG_DATA_HOME") or (os.getenv("HOME") .. "/.local/share")
	local entry = share .. "/hypr/hyde.lua"
	local handle = io.open(entry, "r")
	if not handle then
		error("HyDE is not installed at " .. entry .. ". Run install.sh -r, or point Hyprland at your own config.")
	end
	handle:close()
	dofile(entry)
end

-- Your Hyprland configuration. HyDE never overwrites this file.
--
-- It loads after HyDE's own binds, so settings here take precedence. Replacing
-- a bind needs more than that: see below. HyDE's defaults live in
-- ~/.local/share/hypr/lua/ and are overwritten on every update, so edits there
-- do not survive.
--
-- Adding a keybind:
--
--     hl.bind("SUPER + SHIFT + SPACE", hl.dsp.exec_cmd(hyde.sh.gamelauncher()), {
--         description = "[Utilities] game launcher",
--     })
--
-- Replacing one of HyDE's: bind the same combination again and yours takes
-- over, but copy its flags across as well. A bind counts as the same one only
-- when its flags match, and `description` is not a flag — miss one and both
-- binds stay live on that combination. Copy the whole options table from
-- ~/.local/share/hypr/lua/key_binds.lua and change only what you need:
--
--     hl.bind("F9", hl.dsp.exec_cmd(hyde.sh.volumecontrol("-o", "m")), {
--         locked = true,
--         description = "[Hardware Controls|Audio] un/mute output",
--     })
--
-- Press SUPER + / to see what is actually loaded, your own binds included.
-- The full reference is KEYBINDINGS.md in the HyDE repository.
--
-- Other Lua files next to this one can be pulled in with require("name").

-- Per-monitor scaling: internal laptop panels (generic eDP-* connectors)
-- keep a readable fixed scale instead of the aggressive auto value, and any
-- other output lands to the right at native scale. No machine-specific
-- names, positions or descriptions are tracked.
for _, output in ipairs({ "eDP-1", "eDP-2" }) do
	hl.monitor({
		output = output,
		mode = "preferred",
		position = "0x0",
		scale = 1.25,
	})
end

hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto-right",
	scale = 1,
})

-- HyDE's default notification launcher targets dunst, which is not installed;
-- swaync.service owns the daemon. Blank it so start_up.lua skips the spawn.
hyde.config.start.notifications = ""

-- The network menu opens on demand from Waybar; NetworkManager owns the connection.
-- XDG autostart is disabled separately in autostart/nm-applet.desktop.
hyde.config.start.applet_network_manager = ""

-- Solid-first spacing and depth: keep windows opaque and every user-owned
-- surface fully solid; only Kitty retains a small transparency. Blur is
-- intentionally disabled because the diffuse backdrop is uncomfortable to use.
hl.config({
	cursor = {
		-- Use the native Future-cyan Hyprcursor build; XCursor remains the fallback.
		enable_hyprcursor = true,
	},
	input = {
		kb_layout = "es,latam",
	},
	general = {
		border_size = 2,
		gaps_in = 2,
		-- Compact uniform air on every edge: the bar keeps its own 3px float
		-- above the 24px layout, and windows hold a matching rhythm around.
		gaps_out = 4,
	},
	decoration = {
		rounding = 10,
		-- 2.0 is a circle and 4.0 a squircle; 2.4 keeps corners soft, not squared.
		rounding_power = 2.4,
		active_opacity = 1,
		inactive_opacity = 1,
		fullscreen_opacity = 1,
		blur = {
			enabled = false,
			popups = false,
			special = false,
			input_methods = false,
		},
		-- Palette-driven depth without a diffuse backdrop.
		shadow = {
			enabled = true,
			range = 16,
			render_power = 3,
			offset = { 0, 4 },
			color = "rgba(061b2b47)",
			color_inactive = "rgba(061b2b26)",
		},
		glow = {
			enabled = false,
		},
	},
})

-- Free ALT+P for omp/pi's model picker (app.model.selectTemporary); it would
-- otherwise always fire HyDE's pseudotile dispatcher before reaching the
-- terminal. Pseudotiling remains reachable from the SUPER+/ keybind sheet.
hl.unbind("ALT + P")

-- HyDE enables blur on these layer surfaces by default. Disable the diffuse
-- backdrop entirely; the surfaces themselves stay fully opaque.
hl.layer_rule({
	name = "user_solid_layer_surfaces",
	match = {
		namespace = "^(rofi|notifications|swaync-(notification-window|control-center)|logout_dialog|waybar)$",
	},
	blur = false,
	blur_popups = false,
})

hl.bind("SUPER + SPACE", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), {
	description = "[Hardware Controls|Keyboard] switch between Spanish and Latin American layouts",
})

-- Limit the smaller pop-in and gentler deceleration to HyDE's Fast preset.
-- The selector can switch to another preset or turn animations off.
local preset = package.loaded["lua_state.animations"]
if type(preset) == "table" and preset.key == "fast" then
	hl.curve("user_settle", { type = "bezier", points = { { 0.18, 0.82 }, { 0.24, 1 } } })
	hl.curve("user_exit", { type = "bezier", points = { { 0.36, 0 }, { 0.68, 0.42 } } })
	local scale = hyde.config.anim.duration_scale
	-- Move both desktops together, including on mixed-scale outputs.
	for _, leaf in ipairs({ "workspacesIn", "workspacesOut" }) do
		hl.animation({ leaf = leaf, enabled = true, speed = 3.5 * scale, bezier = "user_settle", style = "slide" })
	end
	hl.animation({ leaf = "fadePopupsIn", enabled = true, speed = 1.6 * scale, bezier = "user_settle" })
	hl.animation({ leaf = "fadePopupsOut", enabled = true, speed = 1.4 * scale, bezier = "user_exit" })
	hl.animation({ leaf = "windowsIn", enabled = true, speed = 3 * scale, bezier = "user_settle", style = "popin 88%" })
	hl.animation({ leaf = "windowsOut", enabled = true, speed = 2 * scale, bezier = "user_exit", style = "popin 92%" })
	hl.animation({ leaf = "windowsMove", enabled = true, speed = 3 * scale, bezier = "user_settle" })
end

-- Keep the slow border gradient independent of window movement.
hl.curve("user_linear", { type = "bezier", points = { { 1, 1 }, { 1, 1 } } })
hl.animation({
	leaf = "borderangle",
	enabled = true,
	speed = 60,
	bezier = "user_linear",
	style = "loop",
})

-- Keep the user-selected readable fonts after theme changes and reloads.
local function set_interface_font(key, value)
	if value and value ~= "" then
		hl.exec_cmd(string.format("gsettings set org.gnome.desktop.interface %s %q", key, tostring(value)))
	end
end

set_interface_font("font-name", hyde.config.ui.font .. " " .. hyde.config.ui.font_size)
set_interface_font("document-font-name", hyde.config.ui.document_font .. " " .. hyde.config.ui.document_font_size)
set_interface_font("monospace-font-name", hyde.config.ui.monospace_font .. " " .. hyde.config.ui.monospace_font_size)
set_interface_font("font-antialiasing", hyde.config.ui.font_antialiasing)
set_interface_font("font-hinting", hyde.config.ui.font_hinting)

-- Lid behaviour: closing the lid locks the session and powers off only the
-- internal panel; the machine keeps running (no suspend, no hibernate). This
-- only holds while systemd-logind ignores the lid, which the overlay's
-- `system` module installs as /etc/systemd/logind.conf.d/10-my-hyde-lid.conf.
-- See memory/decisions/2026-10-03-lid-lock-no-suspend.md.
--
-- libinput reports the lid switch "on" when the lid is CLOSED. "Lid Switch" is
-- the generic ACPI lid device name (PNP0C0D). `locked = true` is the Lua form
-- of `bindl`, so the binds also fire on a locked session. Internal panels are
-- found at runtime by the generic eDP-* connector name; external outputs are
-- never touched, so a docked session keeps running on them.
local function set_internal_panels(action)
	for _, monitor in ipairs(hl.get_monitors()) do
		if tostring(monitor.name):match("^eDP%-") then
			hl.dispatch(hl.dsp.dpms({ action = action, monitor = monitor.name }))
		end
	end
end

hl.bind("switch:on:Lid Switch", function()
	-- Same lock path as SUPER + L (loginctl lock-session -> hypridle lock_cmd).
	hl.exec_cmd(hyde.sh.session.lock())
	set_internal_panels("off")
end, {
	locked = true,
	description = "[Hardware Controls|Lid] lock + internal panel off on lid close (no suspend)",
})
hl.bind("switch:off:Lid Switch", function()
	set_internal_panels("on")
end, {
	locked = true,
	description = "[Hardware Controls|Lid] internal panel on on lid open",
})
