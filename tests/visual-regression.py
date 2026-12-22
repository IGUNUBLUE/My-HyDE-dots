"""Check layout invariants and optionally sample real Rofi/Waybar PNG captures."""
import argparse
import json
import re
import runpy
from pathlib import Path

CONFIG = Path(__file__).resolve().parents[1] / "dotfiles/.config"


def contracts():
    logout = (CONFIG / "wlogout/style_1.css").read_text()
    grid = logout.split("grid {", 1)[1].split("\n}", 1)[0]
    assert "margin: ${mgn}px" in grid
    assert "box-shadow: 0 7px 16px" in grid
    assert logout.count("box-shadow:") == 2 and "box-shadow: none;" in logout
    assert "background-size: 30%;" in logout.split("button:focus", 1)[1].split("}", 1)[0]

    hypr = (CONFIG / "hypr/hyprland.lua").read_text()
    for key, value in {"rounding": 10, "rounding_power": 2.4, "border_size": 2,
                       "gaps_in": 2, "gaps_out": 4}.items():
        assert re.search(rf"^\s*{key}\s*=\s*{re.escape(str(value))},", hypr, re.M), key
    layout = (CONFIG / "waybar/layouts/my-hyde.jsonc").read_text()
    layout = json.loads(re.sub(r"^\s*//.*$", "", layout, flags=re.M))
    assert layout["height"] == 24
    assert layout["margin-left"] == layout["margin-right"] == 4
    assert layout["custom/cpuinfo"]["format"] == "  {0}"
    assert layout["battery"]["states"]["warning"] == 30
    assert layout["battery"]["states"]["critical"] == 20
    assert layout["custom/gpuinfo"]["interval"] == 10
    network_mod = json.loads((CONFIG / "waybar/modules/network-connections.jsonc").read_text())["custom/network-status"]
    assert "interval" not in network_mod
    brightness_mod = json.loads((CONFIG / "waybar/modules/brightness-panel.jsonc").read_text())["custom/brightness-panel"]
    assert brightness_mod["interval"] == 60 and brightness_mod["signal"] == 8
    gpu = runpy.run_path(str(CONFIG.parent / ".local/bin/my-hyde-gpuinfo"))["format_status"]
    for symbol in "":
        sample = {"text": symbol + " 58.28°C", "tooltip": symbol + " 58.28°C",
                  "class": ["temp-55", "util-20"], "percentage": 58}
        expected = dict(sample, text="󰢮 \u200958°C", tooltip=symbol + " 58°C")
        assert json.loads(gpu(json.dumps(sample))) == expected
    suspended = {"text": "󰤂", "tooltip": "Suspended mode"}
    assert json.loads(gpu(json.dumps(suspended))) == suspended
    assert gpu("unavailable") == "unavailable"
    calendar = layout["clock"]["calendar"]["format"]
    assert all("color" not in markup for markup in calendar.values())
    assert "<u>" in calendar["today"]
    rules = layout["hyprland/window"]["rewrite"]
    for app, icon in (("Google Chrome", ""), ("GitHub", "")):
        for separator in (" - ", " — "):
            title = "Proyecto" + separator + app
            match = next((value for pattern, value in rules.items() if re.fullmatch(pattern, title)), "")
            assert match.strip() == "$1 " + icon, title
    rofi = (CONFIG / "rofi/themes/style_3.rasi").read_text()
    assert "num-filtered-rows" in rofi and "textbox-search" in rofi
    assert "size: 2.6em;" in rofi and "width: 2.6em;" in rofi
    network_rasi = (CONFIG / "rofi/network.rasi").read_text()
    assert "border-radius: 10px;" in network_rasi
    assert "textbox-search" in network_rasi and "prompt" in network_rasi and "num-filtered-rows" in network_rasi
    kitty = (CONFIG / "kitty/kitty.conf").read_text()
    inset = re.search(r"^window_padding_width\s+\d+\s+(\d+)$", kitty, re.M)
    margin = re.search(r"^tab_bar_margin_width\s+(\d+)$", kitty, re.M)
    assert inset and margin and inset[1] == margin[1]
    print("Desktop geometry, calendar, title rules and launcher alignment passed.")


def raster(path, scale, size):
    import gi
    gi.require_version("GdkPixbuf", "2.0")
    from gi.repository import GdkPixbuf
    image = GdkPixbuf.Pixbuf.new_from_file(str(path))
    assert (image.get_width(), image.get_height()) == tuple(int(v * scale) for v in size), path
    data = image.get_pixels()

    def rgb(x, y):
        pos = int(y * scale) * image.get_rowstride() + int(x * scale) * image.get_n_channels()
        return data[pos:pos + 3].hex().upper()
    return rgb


def inspect(directory, theme, percent):
    family, mode = theme.split()
    base = directory / f"despues-{family}{mode}-{percent}"
    colors = (CONFIG / "hyde/themes" / f"LAGC {theme}" / "rofi.theme").read_text()
    palette = dict(re.findall(r"([\w-]+):\s*#([0-9A-F]{6})FF;", colors))
    bg, selected = palette["main-bg"], palette["select-bg"]
    scale = percent / 100
    rofi = raster(f"{base}-rofi.png", scale, (740, 660))
    bar = raster(f"{base}-bar.png", scale, (440, 30))
    # Flat interior pixels avoid antialiasing, wallpaper, live readings and icon choice.
    # The taller search field and gap move the list 3 logical pixels down.
    first_row_top = 148
    assert rofi(480, 109) == bg and rofi(610, first_row_top) == selected, base
    assert rofi(610, first_row_top - 2) == bg, base
    assert rofi(190, first_row_top + 2) == selected and rofi(181, first_row_top) == bg, base
    assert rofi(21, 109) != bg and rofi(110, 195) == palette["main-fg"], base
    assert rofi(666, 568) == bg, base
    # Detect missing / clipped rows by looking for text at each row's baseline.
    for row in range(7):
        center = first_row_top + 30 + row * 61
        surface = selected if row == 0 else bg
        ink = [y for y in range(center - 18, center + 19)
               if any(rofi(x, y) != surface for x in range(251, 313))]
        assert ink and min(ink) > center - 17 and max(ink) < center + 17, (base, row, ink)
    assert sum(bar(x, 7) == bg for x in range(20, 370)) > 280, base
    print(f"{theme} {percent}% passed")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("captures", nargs="?", type=Path)
    args = parser.parse_args()
    contracts()
    if args.captures:
        for name in ("Tech Light", "Tech Dark", "Calm Light", "Calm Dark"):
            for percent in (100, 125):
                inspect(args.captures, name, percent)
