#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

copy_dot() {
    local source=$1 destination=$2
    [[ -f "$source" ]] || { printf 'Missing source: %s\n' "$source" >&2; exit 1; }
    install -Dm0644 -- "$source" "$destination"
}

copy_theme() {
    local theme_name=$1 source_dir
    source_dir="$HOME/.config/hyde/themes/$theme_name"
    local source relative

    for source in .sort hypr.theme kitty.theme rofi.theme theme.dcol waybar.theme; do
        copy_dot "$source_dir/$source" "$repo_dir/dotfiles/.config/hyde/themes/$theme_name/$source"
    done
}

mkdir -p "$repo_dir/dotfiles/.config/hyde"
sed "s|$HOME|@HOME@|g" "$HOME/.config/hyde/config.toml" > "$repo_dir/dotfiles/.config/hyde/config.toml.in"
# Snapshot only the declared Herdr/Radar appearance keys, never session/plugin state.
for item in herdr-theme herdr-radar; do
    if [[ $item == herdr-theme ]]; then live="$HOME/.config/herdr/config.toml"; else live="$HOME/.config/herdr/plugins/config/hhdebb.herdr-radar/config.toml"; fi
    profile="$repo_dir/dotfiles/.config/hyde/$item.toml"
    python "$repo_dir/tools/merge-toml-overlay.py" --snapshot "$live" "$profile" "$profile"
done
copy_dot "$HOME/.config/environment.d/90-cursor-theme.conf" "$repo_dir/dotfiles/.config/environment.d/90-cursor-theme.conf"
copy_dot "$HOME/.icons/default/index.theme" "$repo_dir/dotfiles/.icons/default/index.theme"
copy_dot "$HOME/.local/share/icons/default/index.theme" "$repo_dir/dotfiles/.local/share/icons/default/index.theme"
copy_dot "$HOME/.config/hyde/wallbash/always/rofi-frosted.dcol" "$repo_dir/dotfiles/.config/hyde/wallbash/always/rofi-frosted.dcol"
copy_dot "$HOME/.local/bin/my-hyde-rofi-selection" "$repo_dir/dotfiles/.local/bin/my-hyde-rofi-selection"
chmod 0755 "$repo_dir/dotfiles/.local/bin/my-hyde-rofi-selection"
copy_theme "LAGC Tech Dark"
copy_theme "LAGC Tech Light"
copy_theme "LAGC Calm Dark"
copy_theme "LAGC Calm Light"
copy_dot "$HOME/.config/hypr/hyprland.lua" "$repo_dir/dotfiles/.config/hypr/hyprland.lua"
copy_dot "$HOME/.config/hypr/hypridle.conf" "$repo_dir/dotfiles/.config/hypr/hypridle.conf"
copy_dot "$HOME/.config/waybar/layouts/my-hyde.jsonc" "$repo_dir/dotfiles/.config/waybar/layouts/my-hyde.jsonc"
sed "s|$HOME|@HOME@|g" "$HOME/.config/networkmanager-dmenu/config.ini" > "$repo_dir/dotfiles/.config/networkmanager-dmenu/config.ini.in"
copy_dot "$HOME/.config/rofi/network.rasi" "$repo_dir/dotfiles/.config/rofi/network.rasi"
sed "s|$HOME|@HOME@|g" "$HOME/.local/share/applications/networkmanager_dmenu.desktop" > "$repo_dir/dotfiles/.local/share/applications/networkmanager_dmenu.desktop.in"
copy_dot "$HOME/.config/waybar/modules/network-connections.jsonc" "$repo_dir/dotfiles/.config/waybar/modules/network-connections.jsonc"
copy_dot "$HOME/.config/autostart/nm-applet.desktop" "$repo_dir/dotfiles/.config/autostart/nm-applet.desktop"
copy_dot "$HOME/.local/bin/my-hyde-network" "$repo_dir/dotfiles/.local/bin/my-hyde-network"
chmod 0755 "$repo_dir/dotfiles/.local/bin/my-hyde-network"
copy_dot "$HOME/.local/bin/my-hyde-network-status" "$repo_dir/dotfiles/.local/bin/my-hyde-network-status"
chmod 0755 "$repo_dir/dotfiles/.local/bin/my-hyde-network-status"
copy_dot "$HOME/.config/waybar/modules/brightness-panel.jsonc" "$repo_dir/dotfiles/.config/waybar/modules/brightness-panel.jsonc"
copy_dot "$HOME/.config/waybar/modules/disk.jsonc" "$repo_dir/dotfiles/.config/waybar/modules/disk.jsonc"
copy_dot "$HOME/.config/waybar/user-style.css" "$repo_dir/dotfiles/.config/waybar/user-style.css"
# Copy only the managed block, never unrelated user rules.
gtk_css="$HOME/.config/gtk-3.0/gtk.css"
if [[ -f "$gtk_css" && ! -L "$gtk_css" ]] && grep -Fxq '/* My-HyDE-dots GTK3 spacing */' "$gtk_css" && grep -Fxq '/* End My-HyDE-dots GTK3 spacing */' "$gtk_css"; then
    sed -n '/^\/\* My-HyDE-dots GTK3 spacing \*\/$/,/^\/\* End My-HyDE-dots GTK3 spacing \*\/$/p' "$gtk_css" > "$repo_dir/dotfiles/.config/gtk-3.0/gtk.css"
fi
copy_dot "$HOME/.config/swaync/user-style.css" "$repo_dir/dotfiles/.config/swaync/user-style.css"
copy_dot "$HOME/.local/bin/my-hyde-swaync" "$repo_dir/dotfiles/.local/bin/my-hyde-swaync"
chmod 0755 "$repo_dir/dotfiles/.local/bin/my-hyde-swaync"
copy_dot "$HOME/.config/systemd/user/swaync.service.d/20-my-hyde.conf" "$repo_dir/dotfiles/.config/systemd/user/swaync.service.d/20-my-hyde.conf"
copy_dot "$HOME/.config/hyde/wallbash/always/swaync-panel.dcol" "$repo_dir/dotfiles/.config/hyde/wallbash/always/swaync-panel.dcol"
copy_dot "$HOME/.config/wlogout/style_1.css" "$repo_dir/dotfiles/.config/wlogout/style_1.css"
copy_dot "$HOME/.config/rofi/themes/style_3.rasi" "$repo_dir/dotfiles/.config/rofi/themes/style_3.rasi"
copy_dot "$HOME/.config/rofi/themes/clipboard.rasi" "$repo_dir/dotfiles/.config/rofi/themes/clipboard.rasi"
copy_dot "$HOME/.config/rofi/themes/selector.rasi" "$repo_dir/dotfiles/.config/rofi/themes/selector.rasi"
copy_dot "$HOME/.config/kitty/kitty.conf" "$repo_dir/dotfiles/.config/kitty/kitty.conf"
copy_dot "$HOME/.config/satty/config.toml" "$repo_dir/dotfiles/.config/satty/config.toml"
copy_dot "$HOME/.config/zsh/user.zsh" "$repo_dir/dotfiles/.config/zsh/user.zsh"
copy_dot "$HOME/.local/bin/hyde-brightness-panel" "$repo_dir/dotfiles/.local/bin/hyde-brightness-panel"
chmod 0755 "$repo_dir/dotfiles/.local/bin/hyde-brightness-panel"
copy_dot "$HOME/.local/bin/my-hyde-gpuinfo" "$repo_dir/dotfiles/.local/bin/my-hyde-gpuinfo"
chmod 0755 "$repo_dir/dotfiles/.local/bin/my-hyde-gpuinfo"
copy_dot "$HOME/.config/hyde/qt-menu.ini" "$repo_dir/dotfiles/.config/hyde/qt-menu.ini"
copy_dot "$HOME/.config/fontconfig/fonts.conf" "$repo_dir/dotfiles/.config/fontconfig/fonts.conf"
copy_dot "$HOME/.local/bin/my-hyde-qt-menu" "$repo_dir/dotfiles/.local/bin/my-hyde-qt-menu"
chmod 0755 "$repo_dir/dotfiles/.local/bin/my-hyde-qt-menu"

# Wallbash theme-switch hooks (GTK refresh, Waybar guard, rhun and Herdr app
# follow) and the rhun themes they select. The Herdr app theme JSON files are
# generated by tools/herdr-app-themes.py and never copied back from the live app.
for hook in gtk-dark-mode:my-hyde-gtk-dark-mode waybar-guard:my-hyde-waybar-guard rhun-theme:my-hyde-rhun-theme herdr-app-theme:my-hyde-herdr-app-theme vscodium-theme:my-hyde-vscodium-theme t3-theme:my-hyde-t3-theme; do
    copy_dot "$HOME/.config/hyde/wallbash/always/${hook%%:*}.dcol" "$repo_dir/dotfiles/.config/hyde/wallbash/always/${hook%%:*}.dcol"
    copy_dot "$HOME/.config/hyde/wallbash/scripts/${hook#*:}.sh" "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/${hook#*:}.sh"
    chmod 0755 "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/${hook#*:}.sh"
done
for theme in lagc-calm-dark lagc-calm-light lagc-tech-dark lagc-tech-light; do
    copy_dot "$HOME/.config/rhun/themes/$theme.theme" "$repo_dir/dotfiles/.config/rhun/themes/$theme.theme"
done

# Snapshot only the four overlay-owned T3 Code theme files, never client state.
for theme in lagc-calm-dark lagc-calm-light lagc-tech-dark lagc-tech-light; do
    if [[ -f "$HOME/.t3/userdata/themes/$theme.json" ]]; then
        copy_dot "$HOME/.t3/userdata/themes/$theme.json" "$repo_dir/dotfiles/.t3/userdata/themes/$theme.json"
    fi
done

# System files installed by the `system` module (world-readable, no sudo).
for relative in etc/systemd/logind.conf.d/10-my-hyde-lid.conf; do
    if [[ -f "/$relative" ]]; then
        copy_dot "/$relative" "$repo_dir/system/$relative"
    else
        printf 'Not installed, kept tracked copy: /%s\n' "$relative" >&2
    fi
done

printf 'Snapshot updated. Review with: git diff\n'
