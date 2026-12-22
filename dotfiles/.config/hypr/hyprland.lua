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

-- Derive a theme-tinted shadow from the active Wallbash palette so Calm themes
-- get warm espresso shadows and Tech themes keep cool midnight depth.
local function theme_shadows()
	local colors = package.loaded["lua_state.colors"]
	if type(colors) ~= "table" then
		return "rgba(061b2b47)", "rgba(061b2b26)"
	end
	local function parse_hex(hex)
		if type(hex) ~= "string" or not hex:match("^%x%x%x%x%x%x$") then
			return nil
		end
		return tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
	end
	local pr, pg, pb = parse_hex(colors._pry1)
	local tr, tg, tb = parse_hex(colors._txt1)
	if not pr or not tr then
		return "rgba(061b2b47)", "rgba(061b2b26)"
	end
	local bg_luma = pr * 299 + pg * 587 + pb * 114
	local fg_luma = tr * 299 + tg * 587 + tb * 114
	local is_dark = bg_luma < fg_luma
	local sr, sg, sb = is_dark and pr or tr, is_dark and pg or tg, is_dark and pb or tb
	-- Deepen the theme's darkest ink tone so shadows stay crisp, never muddy.
	local r = math.floor(sr * 0.55)
	local g = math.floor(sg * 0.55)
	local b = math.floor(sb * 0.55)
	local active_alpha = is_dark and "66" or "38"
	local inactive_alpha = is_dark and "36" or "1c"
	return string.format("rgba(%02x%02x%02x%s)", r, g, b, active_alpha),
		string.format("rgba(%02x%02x%02x%s)", r, g, b, inactive_alpha)
end

local shadow_color, shadow_color_inactive = theme_shadows()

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
	render = {
		-- Bypass compositor for fullscreen video/games and use lower-latency
		-- frame scheduling on 144 Hz panels.
		direct_scanout = 2,
		new_render_scheduling = true,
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
			color = shadow_color,
			color_inactive = shadow_color_inactive,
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
		namespace = "^(rofi|notifications|swaync-(notification-window|control-center)|logout_dialog|waybar|hyde-brightness-popup)$",
	},
	blur = false,
	blur_popups = false,
})

hl.layer_rule({
	name = "user_swaync_panel_motion",
	match = {
		namespace = "^swaync-control-center$",
	},
	animation = "slide right",
})

hl.layer_rule({
	name = "user_overlay_popin_motion",
	match = {
		namespace = "^(rofi|hyde-brightness-popup)$",
	},
	animation = "popin 95%",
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
	hl.animation({ leaf = "layersIn", enabled = true, speed = 1.8 * scale, bezier = "user_settle", style = "fade" })
	hl.animation({ leaf = "layersOut", enabled = true, speed = 1.4 * scale, bezier = "user_exit", style = "fade" })
	hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.8 * scale, bezier = "user_settle" })
	hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.4 * scale, bezier = "user_exit" })
	hl.animation({ leaf = "fadePopupsIn", enabled = true, speed = 1.6 * scale, bezier = "user_settle" })
	hl.animation({ leaf = "fadePopupsOut", enabled = true, speed = 1.4 * scale, bezier = "user_exit" })
	hl.animation({ leaf = "windowsIn", enabled = true, speed = 3 * scale, bezier = "user_settle", style = "popin 88%" })
	hl.animation({ leaf = "windowsOut", enabled = true, speed = 2 * scale, bezier = "user_exit", style = "popin 92%" })
	hl.animation({ leaf = "windowsMove", enabled = true, speed = 3 * scale, bezier = "user_settle" })
end

-- Keep the 45-degree LAGC border gradient static when idle so the compositor
-- can rest via damage tracking instead of redrawing continuously at 144 Hz.
hl.animation({
	leaf = "borderangle",
	enabled = false,
})

-- Keep the user-selected readable fonts after theme changes and reloads,
-- spawning a single shell and writing only keys whose value actually changed.
local function sh_quote(s)
	return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

local font_sync = {}
for _, pair in ipairs({
	{ "font-name", hyde.config.ui.font .. " " .. hyde.config.ui.font_size },
	{ "document-font-name", hyde.config.ui.document_font .. " " .. hyde.config.ui.document_font_size },
	{ "monospace-font-name", hyde.config.ui.monospace_font .. " " .. hyde.config.ui.monospace_font_size },
	{ "font-antialiasing", hyde.config.ui.font_antialiasing },
	{ "font-hinting", hyde.config.ui.font_hinting },
}) do
	local key, value = pair[1], pair[2]
	if value and value ~= "" then
		font_sync[#font_sync + 1] = string.format(
			'v=%s; [ "$(gsettings get org.gnome.desktop.interface %s 2>/dev/null)" = "\'$v\'" ] || gsettings set org.gnome.desktop.interface %s "$v"',
			sh_quote(value),
			key,
			key
		)
	end
end
if #font_sync > 0 then
	hl.exec_cmd("sh -c " .. sh_quote(table.concat(font_sync, "; ")))
end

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
