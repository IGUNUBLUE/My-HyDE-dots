#!/usr/bin/env bash
set -Eeuo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/my-hyde-dots"
timestamp=$(date +%Y%m%d-%H%M%S)
backup_dir="$state_dir/backups/$timestamp"
install_log="$state_dir/install-$timestamp.log"
dry_run=false
skip_packages=false
assume_yes=false
palette_only=false
qt_menu_only=false
vscodium_theme_only=false
rhun_theme_only=false
t3_theme_only=false
satty_only=false
mime_only=false
network_only=false
herdr_theme_only=false
herdr_app_theme_only=false
only_modules=""

usage() {
    cat <<'EOF'
Usage: ./install.sh [--dry-run] [--skip-packages] [--yes] [--only a,b] [--palette-only] [--qt-menu-only] [--vscodium-theme-only] [--rhun-theme-only] [--t3-theme-only] [--satty-only] [--mime-only] [--network-only] [--herdr-theme-only] [--herdr-app-theme-only]

Applies this personal overlay after an official HyDE installation.
Existing target files are backed up under ~/.local/state/my-hyde-dots/backups/.

  --dry-run            print actions without applying them
  --skip-packages      do not install or remove packages (packages.arch)
  --yes                non-interactive: accept defaults, no prompts
  --only a,b           run only these modules: packages,cursor,config,themes,system,apply
                       (system needs sudo: installs the logind lid drop-in)
  --palette-only       update LAGC colors and Rofi selection without replacing wallpapers
  --qt-menu-only       refresh the Qt menu template and exit
  --vscodium-theme-only  reinstall the VSCodium LAGC themes and exit
  --rhun-theme-only    reinstall the rhun LAGC editor themes and exit
  --t3-theme-only      install the four T3 Code LAGC environment themes
  --satty-only         install Satty's user preferences only (no reload needed)
  --mime-only          merge Dolphin/Ark defaults, preserving other associations
  --network-only       install networkmanager-dmenu and replace the old network interfaces
  --herdr-theme-only   merge Herdr/Radar appearance settings and reload config
  --herdr-app-theme-only  install the LAGC themes and theme-follow hook for the Herdr desktop app
EOF
}

while (($#)); do
    case "$1" in
        --dry-run) dry_run=true ;;
        --palette-only) palette_only=true; skip_packages=true ;;
        --qt-menu-only) qt_menu_only=true; skip_packages=true ;;
        --vscodium-theme-only) vscodium_theme_only=true; skip_packages=true ;;
        --rhun-theme-only) rhun_theme_only=true; skip_packages=true ;;
        --t3-theme-only) t3_theme_only=true; skip_packages=true ;;
        --satty-only) satty_only=true; skip_packages=true ;;
        --mime-only) mime_only=true; skip_packages=true ;;
        --network-only) network_only=true ;;
        --herdr-theme-only) herdr_theme_only=true; skip_packages=true ;;
        --herdr-app-theme-only) herdr_app_theme_only=true; skip_packages=true ;;
        --skip-packages) skip_packages=true ;;
        --yes|--non-interactive) assume_yes=true ;;
        --only) shift; only_modules=${1:-} ;;
        --only=*) only_modules=${1#--only=} ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

# ---------------------------------------------------------------------------
# Module selection
# ---------------------------------------------------------------------------
modules_all=(packages cursor config themes system apply)
modules=("${modules_all[@]}")
if [[ -n "$only_modules" ]]; then
    modules=()
    IFS=',' read -ra requested <<< "$only_modules"
    for m in "${requested[@]}"; do
        case " ${modules_all[*]} " in
            *" $m "*) modules+=("$m") ;;
            *) printf 'Unknown module: %s\n' "$m" >&2; exit 2 ;;
        esac
    done
fi
$skip_packages && modules=("${modules[@]/packages}")

# Arrays do not survive `export` into the `gum spin -- bash -c` subshells, so
# membership is tracked as a comma-separated string instead.
compute_modules_csv() { MODULES_CSV=",$(IFS=,; echo "${modules[*]}"),"; }
compute_modules_csv

has_module() { [[ $MODULES_CSV == *",$1,"* ]]; }

# ---------------------------------------------------------------------------
# UI layer — clack-style chrome when gum + TTY are available, plain otherwise
# ---------------------------------------------------------------------------
sage='#A9C080'; amber='#D4A55C'; terracotta='#D67A6E'; muted='#8B8378'; ink='#E9DFCE'

interactive=false
if [[ -t 0 && -t 1 ]] && ! $dry_run && ! $assume_yes && ! $palette_only && ! $qt_menu_only && ! $vscodium_theme_only && ! $rhun_theme_only && ! $t3_theme_only && ! $satty_only && ! $mime_only && ! $network_only && ! $herdr_theme_only && ! $herdr_app_theme_only; then
    interactive=true
fi

ui_bar()  { gum style --foreground "$muted" '│'; }
ui_head() { gum style --foreground "$amber" --bold '◆'; }
ui_step_done() { printf '%s %s\n' "$(gum style --foreground "$sage" '●')" "$(gum style --foreground "$ink" "$1")"; }
ui_step_fail() {
    printf '%s %s\n' "$(gum style --foreground "$terracotta" '◇')" "$(gum style --foreground "$terracotta" "$1")"
    gum style --foreground "$muted" "   ver log: $install_log"
}
ui_banner() {
    printf '\n%s\n%s\n%s\n%s\n' \
        "$(ui_head)  $(gum style --foreground "$ink" --bold 'My-HyDE-dots')" \
        "$(ui_bar)  $(gum style --foreground "$muted" 'overlay LAGC · HyDE')" \
        "$(ui_bar)  $(gum style --foreground "$muted" "log: $install_log")" \
        "$(ui_bar)"
}

ui_choose() { # ui_choose "pregunta" opt1 opt2…
    local question=$1; shift
    gum choose --header "$(gum style --foreground "$ink" "◇  $question")" \
        --header.foreground "$ink" \
        --cursor '●  ' --cursor.foreground "$sage" \
        --selected.foreground "$sage" --item.foreground "$muted" "$@"
}

ui_multiselect() { # ui_multiselect "pregunta" opt1 opt2…
    local question=$1; shift
    gum choose --no-limit --header "$(gum style --foreground "$ink" "◇  $question · espacio marca, enter confirma")" \
        --header.foreground "$ink" \
        --cursor '●  ' --cursor.foreground "$sage" \
        --selected.foreground "$sage" --item.foreground "$muted" "$@"
}

ui_confirm() { # ui_confirm "pregunta" [default_yes]
    local question=$1 affirmative='Sí'
    gum confirm "$question" --affirmative "$affirmative" --negative 'No' \
        --prompt.foreground "$ink" --selected.foreground "$sage"
}

ui_step() { # ui_step "Label" fn [stream]
    local label=$1 fn=$2 stream_flag=${3:-} rc
    if $interactive; then
        if [[ $stream_flag == stream ]]; then
            # Streaming keeps interactive commands (pacman prompts) visible:
            # output goes to the terminal AND the log at the same time.
            printf '%s\n' "$(gum style --foreground "$muted" "│  $label…")"
            if bash -ec "$fn" 2>&1 | tee -a "$install_log"; then rc=0; else rc=${PIPESTATUS[0]}; fi
        else
            if gum spin --spinner moon --spinner.foreground "$sage" \
                --title "$label" --title.foreground "$ink" \
                -- bash -ec "$fn" >>"$install_log" 2>&1; then rc=0; else rc=$?; fi
        fi
        if ((rc == 130)); then
            ui_bar
            gum style --foreground "$muted" '└  Cancelado por el usuario.'
            exit 130
        elif ((rc != 0)); then
            ui_step_fail "$label"
            exit 1
        fi
        ui_step_done "$label"
    else
        "$fn"
    fi
}

sudo_keepalive() {
    sudo -v || return 1
    ( while sleep 50; do sudo -n true 2>/dev/null || exit; done ) &
    SUDO_KEEPALIVE_PID=$!
}

# ---------------------------------------------------------------------------
# Core helpers (unchanged behavior)
# ---------------------------------------------------------------------------
run() {
    if $dry_run; then
        printf '[dry-run]'
        printf ' %q' "$@"
        printf '\n'
    else
        "$@"
    fi
}

install_vscodium_theme() {
    local required=${1:-false} temporary_dir package

    if ! command -v codium >/dev/null; then
        printf 'VSCodium CLI not found; LAGC VSCodium themes were not installed.\n' >&2
        $required && return 1
        return 0
    fi

    if $dry_run; then
        run python "$repo_dir/tools/package-vscodium-theme.py" --output "/tmp/igunublue.lagc-themes-0.1.0.vsix"
        run codium --install-extension "/tmp/igunublue.lagc-themes-0.1.0.vsix" --force
        return 0
    fi

    temporary_dir=$(mktemp -d)
    package="$temporary_dir/igunublue.lagc-themes-0.1.0.vsix"
    if ! python "$repo_dir/tools/package-vscodium-theme.py" --output "$package"; then
        rm -rf -- "$temporary_dir"
        return 1
    fi
    if ! codium --install-extension "$package" --force; then
        rm -rf -- "$temporary_dir"
        return 1
    fi
    rm -rf -- "$temporary_dir"
}

install_t3_themes() {
    local source target temporary
    for source in "$repo_dir"/dotfiles/.t3/userdata/themes/lagc-*.json; do
        target="$HOME/.t3/userdata/themes/${source##*/}"
        backup_target "$target"
        if $dry_run; then
            printf '[dry-run] atomically install %q to %q\n' "$source" "$target"
        else
            mkdir -p -- "${target%/*}"
            temporary=$(mktemp "${target%/*}/.lagc-theme.XXXXXXXX")
            install -m 0644 -- "$source" "$temporary"
            mv -f -- "$temporary" "$target"
        fi
    done
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/t3-theme.dcol" "$HOME/.config/hyde/wallbash/always/t3-theme.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-t3-theme.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-t3-theme.sh" 0755
    local wallbash_apply="$HOME/.local/lib/hyde/color.set.sh"
    if [[ -x $wallbash_apply && -f ${XDG_CACHE_HOME:-$HOME/.cache}/hyde/wall.set ]]; then
        backup_target "$HOME/.t3/userdata/.wallbash-mode"
        run "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/t3-theme.dcol"
    fi
}

install_rhun_theme() {
    # rhun loads user themes from ~/.config/rhun/themes/*.theme and its active
    # theme from [ui] theme in ~/.config/rhun/config. The .theme files are plain
    # data with no dependency on the rhun binary; the Wallbash always/ hook keeps
    # [ui] theme in step with the active HyDE theme on every theme switch.
    local source_dir="$repo_dir/dotfiles/.config/rhun/themes"
    local wallbash_dir="$repo_dir/dotfiles/.config/hyde/wallbash"
    local source relative wallbash_apply

    if ! python "$repo_dir/tools/validate-rhun-themes.py" --check; then
        return 1
    fi
    while IFS= read -r -d '' source; do
        relative=${source#"$source_dir"/}
        install_dot "$source" "$HOME/.config/rhun/themes/$relative"
    done < <(find "$source_dir" -type f -name '*.theme' -print0)
    install_dot "$wallbash_dir/always/rhun-theme.dcol" "$HOME/.config/hyde/wallbash/always/rhun-theme.dcol"
    install_dot "$wallbash_dir/scripts/my-hyde-rhun-theme.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-rhun-theme.sh" 0755

    # Render the hook once so rhun follows the current theme before the next
    # switch; later switches run it through the always/ pipeline.
    wallbash_apply="$HOME/.local/lib/hyde/color.set.sh"
    if [[ -x $wallbash_apply && -f ${XDG_CACHE_HOME:-$HOME/.cache}/hyde/wall.set ]]; then
        if $dry_run; then
            run "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/rhun-theme.dcol"
        else
            "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/rhun-theme.dcol" >/dev/null 2>&1 || true
        fi
    fi
}

install_herdr_app_theme() {
    # The Herdr desktop app (herdr-app, not the Herdr TUI) loads themes from
    # ~/.config/herdr-app/themes/<name>.json and the active one from "theme" in
    # settings.json, both applied live. The Wallbash always/ hook keeps "theme"
    # in step with the active HyDE theme. Skipped when the app was never started,
    # because the app creates and owns its directory.
    local source_dir="$repo_dir/dotfiles/.config/herdr-app/themes"
    local wallbash_dir="$repo_dir/dotfiles/.config/hyde/wallbash"
    local source wallbash_apply

    if ! python "$repo_dir/tools/herdr-app-themes.py" --check; then
        return 1
    fi
    if [[ ! -d "$HOME/.config/herdr-app" ]]; then
        printf 'Herdr desktop app not initialised (no ~/.config/herdr-app); skipping its LAGC themes.\n'
        return 0
    fi
    while IFS= read -r -d '' source; do
        install_dot "$source" "$HOME/.config/herdr-app/themes/${source#"$source_dir"/}"
    done < <(find "$source_dir" -type f -name '*.json' -print0)
    install_dot "$wallbash_dir/always/herdr-app-theme.dcol" "$HOME/.config/hyde/wallbash/always/herdr-app-theme.dcol"
    install_dot "$wallbash_dir/scripts/my-hyde-herdr-app-theme.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-herdr-app-theme.sh" 0755

    # Render the hook once so the app matches the current theme immediately.
    wallbash_apply="$HOME/.local/lib/hyde/color.set.sh"
    if [[ -x $wallbash_apply && -f ${XDG_CACHE_HOME:-$HOME/.cache}/hyde/wall.set ]]; then
        if $dry_run; then
            run "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/herdr-app-theme.dcol"
        else
            "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/herdr-app-theme.dcol" >/dev/null 2>&1 || true
        fi
    fi
}

backup_target() {
    local target=$1 relative
    relative=${target#"$HOME"/}
    if [[ ! -e "$target" && ! -L "$target" ]]; then
        if $dry_run; then
            printf '[dry-run] mark-created %q\n' "$relative"
        else
            mkdir -p "$backup_dir"
            printf '%s\n' "$relative" >> "$backup_dir/.created"
        fi
        return 0
    fi
    if [[ -d "$target" && ! -L "$target" ]]; then
        if $dry_run; then
            printf '[dry-run] mark-tree %q\n' "$relative"
        else
            mkdir -p "$backup_dir"
            printf '%s\n' "$relative" >> "$backup_dir/.trees"
        fi
    fi
    run mkdir -p "$backup_dir/$(dirname -- "$relative")"
    run cp -a -- "$target" "$backup_dir/$relative"
}

install_dot() {
    local source=$1 target=$2 mode=${3:-0644}
    backup_target "$target"
    run install -Dm"$mode" -- "$source" "$target"
}

install_tree() {
    local source=$1 target=$2

    [[ -d "$source" ]] || {
        printf 'Install tree is missing: %s\n' "$source" >&2
        return 1
    }
    backup_target "$target"
    if [[ -d "$target" && ! -L "$target" ]]; then
        run rm -rf -- "$target"
    else
        run rm -f -- "$target"
    fi
    run mkdir -p -- "$(dirname -- "$target")"
    run cp -a -- "$source" "$target"
}

backup_cursor_state() {
    if $dry_run; then
        printf '[dry-run] record GTK cursor state\n'
        return 0
    fi
    command -v gsettings >/dev/null || return 0
    local cursor_theme cursor_size
    cursor_theme=$(gsettings get org.gnome.desktop.interface cursor-theme)
    cursor_theme=${cursor_theme#\'}
    cursor_theme=${cursor_theme%\'}
    cursor_size=$(gsettings get org.gnome.desktop.interface cursor-size)
    mkdir -p "$backup_dir"
    printf 'theme=%s\nsize=%s\n' "$cursor_theme" "$cursor_size" > "$backup_dir/.cursor-state"
}

install_theme_files() {
    local theme_name=$1 source_dir
    source_dir="$repo_dir/dotfiles/.config/hyde/themes/$theme_name"
    local source relative

    while IFS= read -r -d '' source; do
        relative=${source#"$source_dir"/}
        install_dot "$source" "$HOME/.config/hyde/themes/$theme_name/$relative"
    done < <(find "$source_dir" -type f -print0)
}

link_theme_wallpaper() {
    local theme_name=$1 wallpaper=$2 theme_dir wallpaper_dir target
    theme_dir="$HOME/.config/hyde/themes/$theme_name"
    wallpaper_dir="$theme_dir/wallpapers"
    target="$theme_dir/wall.set"

    if ! $dry_run && [[ ! -f "$wallpaper" ]]; then
        return 0
    fi
    if [[ ! -d "$wallpaper_dir" ]]; then
        backup_target "$wallpaper_dir"
        run mkdir -p -- "$wallpaper_dir"
    fi

    backup_target "$target"
    run rm -f -- "$target"
    run ln -s -- "$wallpaper" "$target"
}

install_tech_wallpaper() {
    local theme_name=$1 variant=$2
    local wallpaper_dir="$HOME/.config/hyde/themes/$theme_name/wallpapers"
    local filename="lagc-tech-$variant.jpg"
    local target="$wallpaper_dir/$filename"
    local source="$repo_dir/assets/wallpapers/$filename"

    if [[ -n $theme_wallpaper ]]; then
        local tint modulate amount
        case "$variant" in
            dark)  tint='#061B2B'; amount=30; modulate=88,105,100 ;;
            light) tint='#EAFBFF'; amount=36; modulate=108,92,100 ;;
        esac
        source="$work_dir/$filename"
        run magick "$theme_wallpaper" -auto-orient -strip -resize '3840x2160>' -colorspace sRGB \
            -fill "$tint" -colorize "$amount" -modulate "$modulate" -quality 92 "$source"
    fi

    if [[ ! -d "$wallpaper_dir" ]]; then
        backup_target "$wallpaper_dir"
        run mkdir -p -- "$wallpaper_dir"
    fi
    install_dot "$source" "$target"
    link_theme_wallpaper "$theme_name" "$target"
    # Cache only the selected image. Caching the whole theme also walks every
    # configured custom wallpaper path, which can be unnecessarily expensive.
    run hyde-shell wallpaper --cache wall "$target"
}

generate_calm_wallpaper() {
    local theme_name=$1 variant=$2
    local wallpaper_dir target url output
    wallpaper_dir="$HOME/.config/hyde/themes/$theme_name/wallpapers"
    target="$wallpaper_dir/lagc-calm-$variant.jpg"
    output="$work_dir/lagc-calm-$variant.jpg"

    case "$variant" in
        # Warm low-glare photos matching each palette; fall back to a
        # deterministic gradient when offline so installs never fail.
        dark)  url="https://w.wallhaven.cc/full/7j/wallhaven-7jwx8v.jpg" ;;
        light) url="https://w.wallhaven.cc/full/ly/wallhaven-ly8xwr.jpg" ;;
        *)
            printf 'Unknown LAGC Calm wallpaper variant: %s\n' "$variant" >&2
            return 1
            ;;
    esac

    if [[ ! -d "$wallpaper_dir" ]]; then
        backup_target "$wallpaper_dir"
        run mkdir -p -- "$wallpaper_dir"
    fi
    backup_target "$target"

    if ! $dry_run && curl -fsSL --max-time 30 -o "$output" "$url" && [[ -s "$output" ]]; then
        run magick "$output" -resize '3840x2160>' -strip -quality 92 "$output"
    else
        target="${target%.jpg}.png"
        output="${output%.jpg}.png"
        backup_target "$target"
        if [[ "$variant" == dark ]]; then
            run magick -size 1920x1080 gradient:'#332C26'-'#211D1B' \
                \( -size 1920x1080 xc:black -fill '#A9C080' \
                -draw 'ellipse 1520,180 760,480 0,360' -blur 0x280 -evaluate multiply 0.10 \) \
                -compose screen -composite "$output"
        else
            run magick -size 1920x1080 gradient:'#F4EEE2'-'#E2D7C4' \
                \( -size 1920x1080 xc:black -fill '#DDE7C8' \
                -draw 'ellipse 1520,180 760,480 0,360' -blur 0x280 -evaluate multiply 0.45 \) \
                -compose screen -composite "$output"
        fi
    fi

    run install -m0644 -- "$output" "$target"
    link_theme_wallpaper "$theme_name" "$target"
    run hyde-shell wallpaper --cache wall "$target"
}

remove_target() {
    local target=$1

    [[ -e "$target" || -L "$target" ]] || return 0
    backup_target "$target"
    run rm -f -- "$target"
}

install_qt_menu() {
    local source="" candidate
    for candidate in "${XDG_DATA_HOME:-$HOME/.local/share}/wallbash/theme/kvantum/kvconfig.dcol" \
        /usr/local/share/hyde/wallbash/theme/kvantum/kvconfig.dcol \
        /usr/share/hyde/wallbash/theme/kvantum/kvconfig.dcol; do
        [[ -f "$candidate" ]] && { source="$candidate"; break; }
    done
    [[ -n "$source" ]] || { printf 'Upstream Kvantum template missing.\n' >&2; return 1; }
    install_dot "$repo_dir/dotfiles/.config/hyde/qt-menu.ini" "$HOME/.config/hyde/qt-menu.ini"
    install_dot "$repo_dir/dotfiles/.local/bin/my-hyde-qt-menu" "$HOME/.local/bin/my-hyde-qt-menu" 0755
    local target="$HOME/.config/wallbash/theme/kvantum/kvconfig.dcol"
    backup_target "$target"
    run python "$repo_dir/dotfiles/.local/bin/my-hyde-qt-menu" --prepare "$source" "$target"
}

# ---------------------------------------------------------------------------
# System files (outside $HOME, need sudo)
# ---------------------------------------------------------------------------
# Only these absolute paths may ever be written by the overlay; restore.sh
# enforces the same allowlist. Sources live under system/ in the repository.
# The list is local because arrays do not survive into `bash -c` subshells.
step_system() {
    local system_files=(etc/systemd/logind.conf.d/10-my-hyde-lid.conf)
    local relative source target changed=false
    for relative in "${system_files[@]}"; do
        source="$repo_dir/system/$relative"
        target="/$relative"
        if [[ -f $target ]] && cmp -s -- "$source" "$target"; then
            printf 'Up to date: %s\n' "$target"
            continue
        fi
        if ! $dry_run && ! sudo -v; then
            printf 'sudo unavailable; %s was NOT installed (run ./install.sh --only system).\n' "$target" >&2
            return 0
        fi
        if [[ -e $target ]]; then
            run mkdir -p -- "$backup_dir/.system/$(dirname -- "$relative")"
            run cp -a -- "$target" "$backup_dir/.system/$relative"
        elif $dry_run; then
            printf '[dry-run] mark-system-created %q\n' "$relative"
        else
            mkdir -p "$backup_dir"
            printf '%s\n' "$relative" >> "$backup_dir/.system-created"
        fi
        run sudo install -Dm0644 -- "$source" "$target"
        changed=true
    done
    # logind rereads its configuration on reload (SIGHUP); the session survives.
    if $changed; then
        run sudo systemctl reload systemd-logind
    fi
}

# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------
source "$repo_dir/tools/network.sh"
source "$repo_dir/tools/herdr-theme.sh"

step_packages() {
    local missing=() package
    while IFS= read -r package; do
        [[ -n "$package" && "$package" != \#* ]] || continue
        pacman -Q "$package" >/dev/null 2>&1 || missing+=("$package")
    done < "$repo_dir/packages.arch"
    if ((${#missing[@]})); then
        local options=(-S --needed)
        $assume_yes && options+=(--noconfirm)
        run sudo pacman "${options[@]}" "${missing[@]}"
    fi
    install_network_packages
}

require_config_packages() {
    $dry_run && return 0
    local package
    for package in swaync xsettingsd; do
        pacman -Q "$package" >/dev/null 2>&1 || {
            printf '%s is required by this profile. Install it with sudo pacman -S --needed %s, or include the packages module.\n' "$package" "$package" >&2
            return 1
        }
    done
}

step_cursor() {
    backup_cursor_state
    command -v hyprcursor-util >/dev/null || {
        printf 'hyprcursor-util is required to build the native Future-cyan cursor.\n' >&2
        return 1
    }
    local cursor_stage="$work_dir/Future-cursors"
    local cursor_build="$work_dir/hyprcursor-build"
    cp -a -- "$repo_dir/dotfiles/.local/share/icons/Future-cursors" "$cursor_stage"
    mkdir -p -- "$cursor_build"
    hyprcursor-util --create "$repo_dir/cursor-sources/Future-cyan-hyprcursor" --output "$cursor_build" >/dev/null
    cp -a -- "$cursor_build/theme_Future-cursors/manifest.hl" "$cursor_stage/manifest.hl"
    cp -a -- "$cursor_build/theme_Future-cursors/hyprcursors" "$cursor_stage/hyprcursors"
    cp -a -- "$repo_dir/cursor-sources/Future-cyan-hyprcursor/SOURCE.md" "$cursor_stage/HYPRCURSOR_SOURCE.md"

    install_tree "$cursor_stage" "$HOME/.local/share/icons/Future-cursors"
    install_dot "$repo_dir/dotfiles/.icons/default/index.theme" "$HOME/.icons/default/index.theme"
    install_dot "$repo_dir/dotfiles/.local/share/icons/default/index.theme" "$HOME/.local/share/icons/default/index.theme"
}

install_mime_defaults() {
    local merged
    merged=$(mktemp)
    if ! python "$repo_dir/tools/merge-mime-defaults.py" \
        "$HOME/.config/mimeapps.list" \
        "$repo_dir/dotfiles/.config/hyde/mime-defaults.ini" "$merged"; then
        rm -f -- "$merged"
        return 1
    fi
    install_dot "$merged" "$HOME/.config/mimeapps.list"
    rm -f -- "$merged"
}

backup_cursor_watcher() {
    local unit=gtk3-cursor-fix.path enabled active
    enabled=$(systemctl --user is-enabled "$unit" 2>/dev/null || true)
    active=$(systemctl --user is-active "$unit" 2>/dev/null || true)
    # Unknown states (including a missing user bus) must not be guessed.
    case "$enabled" in enabled|disabled|not-found) ;; *) return 0 ;; esac
    case "$active" in active|inactive|failed) ;; *) return 0 ;; esac
    mkdir -p "$backup_dir"
    printf 'enabled=%s\nactive=%s\n' "$enabled" "$active" > "$backup_dir/.cursor-watcher"
}

step_config() {
    require_config_packages
    require_network_gui
    install_network_config
    install_herdr_theme
    install_mime_defaults
    install_dot "$repo_dir/dotfiles/.config/satty/config.toml" "$HOME/.config/satty/config.toml"
    install_dot "$work_dir/config.toml" "$HOME/.config/hyde/config.toml"
    install_dot "$repo_dir/dotfiles/.config/qt5ct/qt5ct.conf" "$HOME/.config/qt5ct/qt5ct.conf"
    install_dot "$repo_dir/dotfiles/.config/qt6ct/qt6ct.conf" "$HOME/.config/qt6ct/qt6ct.conf"
    install_dot "$repo_dir/dotfiles/.config/fontconfig/fonts.conf" "$HOME/.config/fontconfig/fonts.conf"
    install_dot "$repo_dir/dotfiles/.config/environment.d/90-cursor-theme.conf" "$HOME/.config/environment.d/90-cursor-theme.conf"
    install_dot "$repo_dir/dotfiles/.config/hypr/hypridle.conf" "$HOME/.config/hypr/hypridle.conf"
    install_dot "$repo_dir/dotfiles/.config/waybar/modules/brightness-panel.jsonc" "$HOME/.config/waybar/modules/brightness-panel.jsonc"
    install_dot "$repo_dir/dotfiles/.config/waybar/modules/disk.jsonc" "$HOME/.config/waybar/modules/disk.jsonc"
    install_dot "$repo_dir/dotfiles/.config/waybar/user-style.css" "$HOME/.config/waybar/user-style.css"
    local gtk_css="$HOME/.config/gtk-3.0/gtk.css"
    local gtk_source="$repo_dir/dotfiles/.config/gtk-3.0/gtk.css"
    # Never overwrite an unrelated stylesheet or follow a user symlink.
    if [[ ! -L "$gtk_css" ]] && { [[ ! -e "$gtk_css" ]] || cmp -s "$gtk_source" "$gtk_css"; }; then
        install_dot "$gtk_source" "$gtk_css"
    else
        printf 'Preserving existing GTK3 user stylesheet.\n'
    fi
    install_dot "$repo_dir/dotfiles/.config/swaync/user-style.css" "$HOME/.config/swaync/user-style.css"
    install_dot "$repo_dir/dotfiles/.local/bin/my-hyde-swaync" "$HOME/.local/bin/my-hyde-swaync" 0755
    install_dot "$repo_dir/dotfiles/.config/systemd/user/swaync.service.d/20-my-hyde.conf" "$HOME/.config/systemd/user/swaync.service.d/20-my-hyde.conf"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/swaync-panel.dcol" "$HOME/.config/hyde/wallbash/always/swaync-panel.dcol"
    install_dot "$repo_dir/dotfiles/.config/wlogout/style_1.css" "$HOME/.config/wlogout/style_1.css"
    install_dot "$repo_dir/dotfiles/.config/rofi/themes/style_3.rasi" "$HOME/.config/rofi/themes/style_3.rasi"
    install_dot "$repo_dir/dotfiles/.config/rofi/themes/clipboard.rasi" "$HOME/.config/rofi/themes/clipboard.rasi"
    install_dot "$repo_dir/dotfiles/.config/rofi/themes/selector.rasi" "$HOME/.config/rofi/themes/selector.rasi"
    install_dot "$repo_dir/dotfiles/.config/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf"
    install_dot "$repo_dir/dotfiles/.config/zsh/user.zsh" "$HOME/.config/zsh/user.zsh"
    install_dot "$repo_dir/dotfiles/.local/bin/hyde-brightness-panel" "$HOME/.local/bin/hyde-brightness-panel" 0755
    install_dot "$repo_dir/dotfiles/.local/bin/my-hyde-gpuinfo" "$HOME/.local/bin/my-hyde-gpuinfo" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/rofi-frosted.dcol" "$HOME/.config/hyde/wallbash/always/rofi-frosted.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/btop.dcol" "$HOME/.config/hyde/wallbash/always/btop.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/dunst.dcol" "$HOME/.config/hyde/wallbash/always/dunst.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/opencode.dcol" "$HOME/.config/hyde/wallbash/always/opencode.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/codex.dcol" "$HOME/.config/hyde/wallbash/always/codex.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/gtk-dark-mode.dcol" "$HOME/.config/hyde/wallbash/always/gtk-dark-mode.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/waybar-guard.dcol" "$HOME/.config/hyde/wallbash/always/waybar-guard.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/vscodium-theme.dcol" "$HOME/.config/hyde/wallbash/always/vscodium-theme.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/always/omp.dcol" "$HOME/.config/hyde/wallbash/always/omp.dcol"
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-btop.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-btop.sh" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/dunst.sh" "$HOME/.config/hyde/wallbash/scripts/dunst.sh" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-opencode-theme.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-opencode-theme.sh" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-codex-theme.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-codex-theme.sh" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-gtk-dark-mode.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-gtk-dark-mode.sh" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-waybar-guard.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-waybar-guard.sh" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-vscodium-theme.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-vscodium-theme.sh" 0755
    install_dot "$repo_dir/dotfiles/.config/hyde/wallbash/scripts/my-hyde-omp-theme.sh" "$HOME/.config/hyde/wallbash/scripts/my-hyde-omp-theme.sh" 0755
    # Wallbash skips a template whose target directory does not exist; creating
    # these is a no-op when the agent CLI is not installed.
    run mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/themes" "${CODEX_HOME:-$HOME/.codex}/themes" "${XDG_CONFIG_HOME:-$HOME/.config}/gtk-3.0" "${PI_CODING_AGENT_DIR:-$HOME/.omp/agent}/themes"
    install_dot "$repo_dir/dotfiles/.local/bin/my-hyde-rofi-selection" "$HOME/.local/bin/my-hyde-rofi-selection" 0755
    if ! $dry_run && has_module apply; then
        backup_cursor_watcher
    fi
    install_dot "$repo_dir/dotfiles/.local/bin/gtk3-cursor-fix" "$HOME/.local/bin/gtk3-cursor-fix" 0755
    install_dot "$repo_dir/dotfiles/.config/systemd/user/gtk3-cursor-fix.path" "$HOME/.config/systemd/user/gtk3-cursor-fix.path"
    install_dot "$repo_dir/dotfiles/.config/systemd/user/gtk3-cursor-fix.service" "$HOME/.config/systemd/user/gtk3-cursor-fix.service"
    install_dot "$repo_dir/dotfiles/.config/systemd/user/xsettingsd.service.d/10-restart.conf" "$HOME/.config/systemd/user/xsettingsd.service.d/10-restart.conf"
    install_qt_menu
}

step_themes() {
    install_theme_files "LAGC Tech Dark"
    install_theme_files "LAGC Tech Light"
    install_theme_files "LAGC Calm Dark"
    install_theme_files "LAGC Calm Light"
    install_vscodium_theme
    install_rhun_theme
    install_herdr_app_theme
    install_t3_themes
    remove_target "$HOME/.config/hyde/wallbash/always/rofi-opaque.dcol"
    remove_target "$HOME/.config/hyde/wallbash/theme/lagc-tech-dark-kitty.dcol"
    remove_target "$HOME/.config/hyde/wallbash/always/lagc-tech-dark-waybar.dcol"
    local stale_wallpaper
    for stale_wallpaper in \
        "$HOME/.config/hyde/themes/LAGC Tech Dark/wallpapers/1-dark.png" \
        "$HOME/.config/hyde/themes/LAGC Tech Dark/wallpapers/2-dark.png" \
        "$HOME/.config/hyde/themes/LAGC Tech Dark/wallpapers/3-dark.png" \
        "$HOME/.config/hyde/themes/LAGC Tech Dark/wallpapers/lagc-tech-wallpaper.png" \
        "$HOME/.config/hyde/themes/LAGC Tech Light/wallpapers/1-light.png" \
        "$HOME/.config/hyde/themes/LAGC Tech Light/wallpapers/2-light.png" \
        "$HOME/.config/hyde/themes/LAGC Tech Light/wallpapers/3-light.png" \
        "$HOME/.config/hyde/themes/LAGC Tech Light/wallpapers/lagc-tech-wallpaper.png"; do
        remove_target "$stale_wallpaper"
    done

    install_tech_wallpaper "LAGC Tech Dark" dark
    install_tech_wallpaper "LAGC Tech Light" light
    generate_calm_wallpaper "LAGC Calm Dark" dark
    generate_calm_wallpaper "LAGC Calm Light" light
}

step_apply() {
    if has_module config && [[ -x "$HOME/.local/bin/my-hyde-qt-menu" ]]; then
        "$HOME/.local/bin/my-hyde-qt-menu"
    fi
    if has_module config; then
        hyde-shell config --no-daemon
        apply_network_config
        systemctl --user restart hyde-Hyprland-idle.service
        # HyDE's theme.switch writes xsettingsd.conf but nothing starts the
        # daemon; without it X11/XWayland clients never see live changes.
        systemctl --user add-wants graphical-session.target xsettingsd.service
        systemctl --user start xsettingsd.service 2>/dev/null || true

        # config.toml references Atkinson Hyperlegible Next static weights
        # (SemiBold for Waybar). They are not in the official repos, so install
        # them user-locally; offline failure is non-fatal (fontconfig falls
        # back to the packaged classic family or the default sans).
        local atkinson_dir="$HOME/.local/share/fonts/atkinson" weight
        local atkinson_base="https://raw.githubusercontent.com/googlefonts/atkinson-hyperlegible-next/main/fonts/ttf"
        mkdir -p "$atkinson_dir"
        for weight in Regular Medium SemiBold Bold Italic MediumItalic; do
            curl -fsSL --max-time 30 -o "$atkinson_dir/AtkinsonHyperlegibleNext-$weight.ttf" \
                "$atkinson_base/AtkinsonHyperlegibleNext-$weight.ttf" \
                || printf 'Atkinson Next %s download failed; fontconfig will fall back.\n' "$weight" >&2
        done
        fc-cache -f "$atkinson_dir" >/dev/null 2>&1 || true
        # swaync.service is the notification daemon; hyprland.lua blanks
        # hyde.config.start.notifications, so guarantee the wants link keeps a
        # daemon in the session on fresh installs.
        # The first upstream session already has Dunst owning the notification
        # bus name. Release it before starting this profile's daemon.
        systemctl --user stop "hyde-${XDG_SESSION_DESKTOP:-Hyprland}-notifications.service" dunst.service 2>/dev/null || true
        pkill -u "$(id -u)" -x dunst 2>/dev/null || true
        systemctl --user daemon-reload
        systemctl --user add-wants graphical-session.target swaync.service
        # Processes keep a stale fontconfig map until restarted; without this a
        # running swaync renders notification text as tofu after font install.
        systemctl --user restart swaync.service
        systemctl --user enable --now gtk3-cursor-fix.path 2>/dev/null || true

        # GTK4/libadwaita read the interface font from gsettings (theme.switch
        # only writes gtk-3.0 settings.ini). Take family/size from config.toml's
        # [desktop.ui] so a fresh install matches the declared UI font.
        local ui_font ui_font_size
        ui_font=$(awk -F'"' '/^\[desktop\.ui\]/{s=1} s && /^font = /{print $2; exit}' "$HOME/.config/hyde/config.toml" 2>/dev/null)
        ui_font_size=$(awk -F'=[[:space:]]*' '/^\[desktop\.ui\]/{s=1} s && /^font_size = /{print $2; exit}' "$HOME/.config/hyde/config.toml" 2>/dev/null)
        [[ -n $ui_font ]] && gsettings set org.gnome.desktop.interface font-name "$ui_font ${ui_font_size:-11}"

        # Render the agent CLI themes once on install so the generated files
        # exist before the first manual theme switch; every later switch
        # regenerates them through the wallbash always/ pipeline.
        local wallbash_apply="$HOME/.local/lib/hyde/color.set.sh"
        if [[ -x $wallbash_apply && -f ${XDG_CACHE_HOME:-$HOME/.cache}/hyde/wall.set ]]; then
            "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/opencode.dcol" >/dev/null 2>&1 || true
            "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/codex.dcol" >/dev/null 2>&1 || true
            "$wallbash_apply" --single "$HOME/.config/hyde/wallbash/always/omp.dcol" >/dev/null 2>&1 || true
        fi
    fi

    if has_module themes; then
        # Reapply the active overlay theme so HyDE refreshes its global
        # wallpaper and regenerates colors for every Wallbash consumer.
        local staterc="${XDG_STATE_HOME:-$HOME/.local/state}/hyde/staterc" active_theme
        if [[ -r $staterc ]]; then
            active_theme=$(awk -F'"' '/^HYDE_THEME=/{print $2; exit}' "$staterc")
            case "$active_theme" in
                'LAGC Tech Dark'|'LAGC Tech Light'|'LAGC Calm Dark'|'LAGC Calm Light')
                    hyde-shell theme.switch -s "$active_theme"
                    ;;
            esac
        fi
    fi

    if has_module cursor; then
        hyprctl setcursor Future-cursors 46 >/dev/null 2>&1 || true
        gsettings set org.gnome.desktop.interface cursor-theme Future-cursors
        gsettings set org.gnome.desktop.interface cursor-size 32
        systemctl --user set-environment XCURSOR_THEME=Future-cursors XCURSOR_SIZE=32 HYPRCURSOR_THEME=Future-cursors HYPRCURSOR_SIZE=46
        dbus-update-activation-environment --systemd XCURSOR_THEME=Future-cursors XCURSOR_SIZE=32 HYPRCURSOR_THEME=Future-cursors HYPRCURSOR_SIZE=46
    fi
}

# ---------------------------------------------------------------------------
# Early exits and preflight
# ---------------------------------------------------------------------------
only_install_count=0
$palette_only && ((only_install_count += 1))
$qt_menu_only && ((only_install_count += 1))
$vscodium_theme_only && ((only_install_count += 1))
$rhun_theme_only && ((only_install_count += 1))
$t3_theme_only && ((only_install_count += 1))
$satty_only && ((only_install_count += 1))
$mime_only && ((only_install_count += 1))
$network_only && ((only_install_count += 1))
$herdr_theme_only && ((only_install_count += 1))
$herdr_app_theme_only && ((only_install_count += 1))
if ((only_install_count > 1)); then
    printf 'Use only one focused installation option (--*-only).\n' >&2
    exit 2
fi

# Reach the compositor before any package bootstrap, backup or target write.
# An inherited signature alone may point at an already-closed session.
if ! $dry_run && { $network_only || { ((only_install_count == 0)) && has_module apply; }; }; then
    if ! command -v hyprctl >/dev/null || ! hyprctl monitors >/dev/null 2>&1; then
        printf 'A running Hyprland session is required to apply this overlay. Reboot after installing official HyDE, log in to HyDE, and rerun from its terminal. For file-only installation omit apply with --only packages,cursor,config,themes,system.\n' >&2
        exit 1
    fi
fi

if $palette_only; then
    python "$repo_dir/tools/sync-themes.py"
    python "$repo_dir/tests/theme-contract.py"
    for theme in "LAGC Tech Dark" "LAGC Tech Light" "LAGC Calm Dark" "LAGC Calm Light"; do
        for file in theme.dcol kitty.theme waybar.theme rofi.theme; do
            relative=".config/hyde/themes/$theme/$file"
            install_dot "$repo_dir/dotfiles/$relative" "$HOME/$relative"
        done
    done
    install_dot "$repo_dir/dotfiles/.local/bin/my-hyde-rofi-selection" "$HOME/.local/bin/my-hyde-rofi-selection" 0755
    printf 'Palette files installed. Reselect the current theme to apply. Backup: %s\n' "$backup_dir"
    exit 0
fi

if $vscodium_theme_only; then
    install_vscodium_theme true
    printf 'LAGC VSCodium themes installed. Select one with Preferences: Color Theme.\n'
    exit 0
fi

if $t3_theme_only; then
    install_t3_themes
    printf 'LAGC T3 Code themes installed. Backup: %s\n' "$backup_dir"
    exit 0
fi

if $herdr_app_theme_only; then
    install_herdr_app_theme
    printf 'LAGC Herdr app themes and theme-follow hook installed; the app now follows the active HyDE theme.\n'
    exit 0
fi

if $rhun_theme_only; then
    install_rhun_theme
    printf 'LAGC rhun themes and theme-follow hook installed; rhun now follows the active HyDE theme.\n'
    exit 0
fi

if [[ ! -f "$HOME/.local/share/hypr/hyde.lua" ]] || ! command -v hyde-shell >/dev/null; then
    printf 'HyDE is not installed. Install/update official HyDE first, then rerun this overlay.\n' >&2
    exit 1
fi

if $qt_menu_only; then
    install_qt_menu
    if ! $dry_run; then
        "$HOME/.local/bin/my-hyde-qt-menu"
        printf 'Qt menu preferences installed. Backup: %s\n' "$backup_dir"
    fi
    exit 0
fi

if $satty_only; then
    install_dot "$repo_dir/dotfiles/.config/satty/config.toml" "$HOME/.config/satty/config.toml"
    printf 'Satty preferences installed. Reopen Satty. Backup: %s\n' "$backup_dir"
    exit 0
fi

if $mime_only; then
    install_mime_defaults
    printf 'Dolphin/Ark associations merged. Backup: %s\n' "$backup_dir"
    exit 0
fi

if $herdr_theme_only; then
    install_herdr_theme
    printf 'Herdr appearance settings installed. Backup: %s\n' "$backup_dir"
    exit 0
fi

if $network_only; then
    $skip_packages || install_network_packages
    require_network_gui
    install_network_config
    if ! $dry_run; then
        apply_network_config
    fi
    $skip_packages || remove_legacy_network_applet
    printf 'NetworkManager menu installed. Backup: %s\n' "$backup_dir"
    exit 0
fi

# ---------------------------------------------------------------------------
# Interactive flow
# ---------------------------------------------------------------------------
if $interactive && ! command -v gum >/dev/null; then
    printf 'Para la experiencia interactiva se necesita gum (repo oficial Arch).\n'
    if sudo -v && sudo pacman -S --needed --noconfirm gum; then
        printf '\n'
    else
        interactive=false
    fi
fi
command -v gum >/dev/null 2>&1 || interactive=false

if $interactive; then
    mkdir -p "$state_dir"
    ui_banner

    # An explicit --only selection is final; the picker would override it.
    if [[ -n $only_modules ]]; then
        mode=only
        printf '%s\n' "$(gum style --foreground "$sage" '●')  $(gum style --foreground "$ink" "Módulos: $only_modules")"
        ui_bar
    else
        mode=$(ui_choose '¿Qué instalar?' \
            'Todo (recomendado)' \
            'Solo temas' \
            'Solo cursor' \
            'Personalizado…') || { ui_bar; exit 0; }
        printf '%s\n' "$(gum style --foreground "$sage" '●')  $(gum style --foreground "$ink" "$mode")"
        ui_bar

        case "$mode" in
            'Solo temas')    modules=(themes apply) ;;
            'Solo cursor')   modules=(cursor apply) ;;
            'Personalizado…')
                mapfile -t picked < <(ui_multiselect 'Módulos:' \
                    'Paquetes (pacman)' \
                    'Cursor Future (hyprcursor)' \
                    'Configs base (waybar, kitty, hooks)' \
                    'Temas LAGC + wallpapers + VSCodium + rhun + Herdr app' \
                    'Sistema: tapa bloquea sin suspender (logind, sudo)' \
                    'Aplicar en vivo (reload, fuentes, envs)') || { ui_bar; exit 0; }
                modules=()
                for p in "${picked[@]}"; do
                    case "$p" in
                        Paquetes*)     modules+=(packages) ;;
                        Cursor*)       modules+=(cursor) ;;
                        Configs*)      modules+=(config) ;;
                        Temas*)        modules+=(themes) ;;
                        Sistema*)      modules+=(system) ;;
                        Aplicar*)      modules+=(apply) ;;
                    esac
                done
                ((${#modules[@]})) || { gum style --foreground "$muted" '└  Nada seleccionado.'; exit 0; }
                printf '%s\n' "$(gum style --foreground "$sage" '●')  $(gum style --foreground "$ink" "${picked[*]}")"
                ui_bar
                ;;
        esac
    fi
    compute_modules_csv

    if has_module packages; then
        if ui_confirm '¿Instalar paquetes de pacman y retirar nm-applet/nmrs?'; then
            printf '%s\n' "$(gum style --foreground "$sage" '●')  $(gum style --foreground "$ink" 'Paquetes: sí')"
        else
            modules=("${modules[@]/packages}")
            compute_modules_csv
            printf '%s\n' "$(gum style --foreground "$sage" '●')  $(gum style --foreground "$ink" 'Paquetes: no')"
        fi
        ui_bar
    fi

    if has_module packages || has_module system; then
        if ! sudo_keepalive; then
            if has_module packages; then
                gum style --foreground "$terracotta" '└  Sin sudo no se pueden instalar paquetes.'
                exit 1
            fi
            modules=("${modules[@]/system}")
            compute_modules_csv
            gum style --foreground "$terracotta" '│  Sin sudo: se omite el módulo de sistema (logind).'
            if [[ ${MODULES_CSV//,/} == "" ]]; then
                gum style --foreground "$terracotta" '└  No queda nada que instalar.'
                exit 1
            fi
        fi
        ui_bar
    fi
fi

# ---------------------------------------------------------------------------
# Execute
# ---------------------------------------------------------------------------
theme_wallpaper=${MY_HYDE_WALLPAPER:-}
if has_module themes && [[ -n $theme_wallpaper ]] &&
    [[ ! -f $theme_wallpaper || ! -r $theme_wallpaper ]]; then
    printf 'Cannot read MY_HYDE_WALLPAPER: %s\n' "$theme_wallpaper" >&2
    exit 1
fi
# Fail before changing any target when packages were explicitly skipped.
if has_module config && ! has_module packages; then
    require_config_packages
fi
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"; [[ -n ${SUDO_KEEPALIVE_PID:-} ]] && kill "$SUDO_KEEPALIVE_PID" 2>/dev/null' EXIT

config_tmp="$work_dir/config.toml"
sed "s|@HOME@|$HOME|g" "$repo_dir/dotfiles/.config/hyde/config.toml.in" > "$config_tmp"

export -f run backup_cursor_watcher backup_target install_dot install_tree backup_cursor_state \
    install_theme_files link_theme_wallpaper install_tech_wallpaper \
    generate_calm_wallpaper remove_target install_qt_menu \
    install_vscodium_theme has_module require_config_packages step_packages step_cursor \
    step_config step_themes step_apply install_rhun_theme install_herdr_app_theme install_t3_themes step_system install_mime_defaults \
    network_gui require_network_gui install_network_packages install_network_config remove_old_network_config \
    apply_network_config remove_legacy_network_applet install_herdr_theme
export repo_dir backup_dir work_dir dry_run MODULES_CSV assume_yes theme_wallpaper

$interactive && mkdir -p "$state_dir" && : > "$install_log"

has_module packages && ui_step 'Instalando paquetes' step_packages stream
has_module config && require_config_packages
has_module cursor   && ui_step 'Cursor Future compilado'   step_cursor
has_module config   && ui_step 'Configs aplicadas'         step_config
has_module themes   && ui_step 'Temas LAGC + wallpapers'   step_themes
has_module system   && ui_step 'Tapa sin suspender (logind)' step_system stream
has_module apply && ! $dry_run && ui_step 'Aplicado en vivo' step_apply
if has_module packages && has_module config; then
    ui_step 'Retirando interfaces anteriores' remove_legacy_network_applet stream
fi

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
if $interactive; then
    ui_bar
    printf '%s\n' "$(gum style --foreground "$muted" '└')  $(gum style --foreground "$sage" --bold '✔ Instalado')  $(gum style --foreground "$muted" "· backup en $backup_dir")"
    gum style --foreground "$muted" '   Abre una terminal nueva para cargar el entorno zsh.'
else
    printf 'Installed successfully. Backup: %s\n' "$backup_dir"
    printf 'Open a new terminal to load the restored Zsh environment.\n'
fi
