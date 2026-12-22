"""Build T3 environment themes from the four editor palettes."""
import argparse
import json
from pathlib import Path

DOTS = Path(__file__).resolve().parents[1] / "dotfiles"
SOURCE = DOTS / ".local/share/vscodium/themes/lagc-themes/themes"
TARGET = DOTS / ".t3/userdata/themes"


def mix(base, tint, percent):
    """Opaque sRGB blend so nested surfaces don't accumulate transparency."""
    a, b = (bytes.fromhex(color[1:]) for color in (base, tint))
    return "#" + bytes(round(x + (y - x) * percent / 100) for x, y in zip(a, b)).hex().upper()


def theme(editor):
    c = editor["colors"]
    bg, fg = c["editor.background"], c["editor.foreground"]
    accent = c["focusBorder"]
    panel, border = c["sideBar.background"], c["sideBar.border"]
    active = mix(panel, accent, 19)
    muted = mix(c["descriptionForeground"], fg, 30)
    match = c["editor.findMatchBackground"]
    # The editor can change selected text color. T3 only exposes a selection fill.
    selection = c["terminal.selectionBackground"]
    if editor["name"] == "LAGC Tech Dark":
        selection = mix(bg, selection, 74)

    colors = {
        "chrome": panel, "toolbar": bg, "toolbarForeground": fg, "toolbarBorder": border,
        "surface": panel, "surfaceRaised": c["sideBarSectionHeader.background"],
        "surfaceOverlay": panel, "text": fg, "textMuted": muted, "border": border,
        "focus": accent, "accentForeground": bg, "placeholder": muted,
        "mutedForeground": muted, "secondaryLabel": muted, "iconMuted": muted,
        "sidebar": panel, "sidebarForeground": fg, "sidebarMutedForeground": mix(muted, fg, 45),
        "sidebarBorder": border, "sidebarControlSurface": bg,
        "sidebarRowHover": mix(panel, fg, 6), "sidebarRowActive": active,
        "sidebarRowSelected": mix(panel, accent, 23),
        "messageSurface": mix(bg, accent, 13), "messageForeground": fg,
        "codeBackground": c["textCodeBlock.background"], "codeForeground": fg,
        "searchMatchBackground": mix(bg, match, 30), "searchMatchForeground": fg,
        "searchMatchActiveBackground": match,
        "searchMatchActiveForeground": bg if editor["type"] == "dark" else fg,
        "terminalBackground": bg, "terminalForeground": fg, "terminalCursor": accent,
        "terminalSelection": selection, "error": c["editorError.foreground"],
    }
    # An inset outline on composer-host bleeds through the native rounded corners.
    css = f'.chat-markdown-codeblock {{ outline: 1px solid {border}; outline-offset: -1px; }}'
    return {"name": editor["name"], "appearance": editor["type"], "canvas": bg,
            "accent": accent, "colors": colors, "css": css}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    for family in ("calm", "tech"):
        for mode in ("dark", "light"):
            slug = f"lagc-{family}-{mode}"
            source = SOURCE / f"{slug}-color-theme.json"
            target = TARGET / f"{slug}.json"
            expected = theme(json.loads(source.read_text()))
            if args.write:
                target.write_text(json.dumps(expected, indent=2) + "\n")
            elif json.loads(target.read_text()) != expected:
                raise SystemExit(f"{slug} is stale. Run python tools/t3-themes.py --write")
