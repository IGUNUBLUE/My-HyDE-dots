"""Derive repeated HyDE settings from the tracked hex palettes and desktop fonts."""
import argparse
import json
import re
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "dotfiles/.config/hyde"
SLOTS = {f"{kind}{i}" for kind in ("pry", "txt") for i in range(1, 5)}
SLOTS.update(f"{i}xa{j}" for i in range(1, 5) for j in range(1, 10))


def replace(text, pattern, value):
    result, count = re.subn(pattern, lambda m: m[1] + value, text, flags=re.M)
    if count != 1:
        raise ValueError(f"Expected one match for {pattern}, found {count}")
    return result


def fonts(text):
    config = tomllib.loads(text)
    ui = config["desktop"]["ui"]
    # GTK3 uses its own point size. Waybar has its own family and pixel metrics.
    groups = {"desktop.ui": {"document_font": "font", "document_font_size": "font_size"},
              "gtk3": {"font": "font"}}
    for section in ("notification", "qt5", "qt6"):
        groups[section] = {key: key for key in ("font", "font_size")}
        if section.startswith("qt"):
            groups[section].update(monospace_font="monospace_font", monospace_font_size="monospace_font_size")
    for name in groups.keys() - {"desktop.ui"}:
        if name not in config:
            raise ValueError(f"Missing font section [{name}]")
    sections = re.split(r"(?=^\[)", text, flags=re.M)
    for i, block in enumerate(sections):
        header = block.partition("\n")[0].strip("[]")
        for key, source in groups.get(header, {}).items():
            value = json.dumps(ui[source], ensure_ascii=False)
            block = replace(block, rf'^({key} *= *)(?:[0-9]+|"[^"]*")(?= *($|#))', value)
        sections[i] = block
    result = "".join(sections)
    tomllib.loads(result)
    return result


def theme(directory):
    source = directory / "theme.dcol"
    text = source.read_text()
    entries = re.findall(r'^dcol_(\w+)="([0-9A-F]{6})"$', text, re.M)
    colors = dict(entries)
    if set(colors) != SLOTS or len(entries) != len(SLOTS):
        raise ValueError(f"{source}: expected exactly 44 unique uppercase hexadecimal colors")

    def pair(match):
        key = match[1]
        rgb = ",".join(map(str, bytes.fromhex(colors[key])))
        return f'{match[0]}\ndcol_{key}_rgba="rgba({rgb},\\1)"'

    text = re.sub(r"^dcol_\w+_rgba=.*\n?", "", text, flags=re.M)
    yield source, re.sub(r'^dcol_(\w+)="[0-9A-F]{6}"$', pair, text, flags=re.M)

    waybar = (directory / "waybar.theme").read_text()
    rgb = ", ".join(map(str, bytes.fromhex(colors["pry1"])))
    waybar = replace(waybar, r"^(@define-color bar-bg ).*;$", f"rgba({rgb}, 1.0);")
    roles = {"main-bg": "pry1", "main-fg": "txt1", "wb-act-bg": "pry4", "wb-act-fg": "txt4"}
    if directory.name == "LAGC Tech Dark":
        # The dark desktop uses cobalt for workspaces and cyan for terminal tabs.
        roles["wb-act-bg"] = "2xa5"
        del roles["wb-act-fg"]  # Independent text color lives in waybar.theme.
    if directory.name == "LAGC Tech Light":
        roles["wb-info-fg"] = "4xa5"
    for key, slot in roles.items():
        waybar = replace(waybar, rf"^(@define-color {key} #)[\da-fA-F]{{6}}", colors[slot])
    yield directory / "waybar.theme", waybar

    kitty = (directory / "kitty.theme").read_text()
    for key, slot in {"foreground": "txt1", "background": "pry1", "active_tab_background": "pry4",
                      "active_tab_foreground": "txt4", "mark1_background": "pry4", "mark1_foreground": "txt4"}.items():
        kitty = replace(kitty, rf"^({key} +#)[\da-fA-F]{{6}}", colors[slot])
    yield directory / "kitty.theme", kitty

    rofi = (directory / "rofi.theme").read_text()
    menu = {"main-bg": "pry1", "main-fg": "txt1", "main-br": "1xa3", "main-ex": "pry2"}
    if directory.name != "LAGC Tech Light":
        menu.update({"select-bg": "4xa8", "select-fg": "4xa1"})
    for key, slot in menu.items():
        rofi = replace(rofi, rf"^( +{key}: +#)[\da-fA-F]{{8}}", colors[slot] + "FF")
    yield directory / "rofi.theme", rofi


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="update tracked files instead of checking them")
    args = parser.parse_args()
    config = ROOT / "config.toml.in"
    outputs = {config: fonts(config.read_text())}
    for family in ("Calm", "Tech"):
        for mode in ("Dark", "Light"):
            outputs.update(theme(ROOT / "themes" / f"LAGC {family} {mode}"))
    changes = {path: text for path, text in outputs.items() if path.read_text() != text}
    for path, text in changes.items():
        print(path.relative_to(ROOT))
        if args.write:
            path.write_text(text)
    if changes and not args.write:
        raise SystemExit("Derived settings differ. Run python tools/sync-themes.py --write and review the diff.")


if __name__ == "__main__":
    main()
