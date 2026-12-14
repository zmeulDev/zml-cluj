#!/usr/bin/env python3
"""Build a flat, macOS-style 'squircle' Omarchy icon set from the Papercraft glyphs.

Each app's Papercraft glyph (shipped with Omarchy) is drawn in white on a flat,
single-color superellipse tile. Details a glyph draws as shadows become
tile-colored cut-outs. *-logo icons (used as plain marks, not app tiles) are
copied unchanged so they keep looking like Papercraft.

Usage: make_squircle.py [output dir]   (default: ~/.config/omarchy/icons/squircle)
Then:  omarchy icons set squircle
Tile colors per app are in EXPLICIT below; other apps get a color by hash.
"""
import hashlib, math, os, re, sys
from pathlib import Path

SRC = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "icons" / "papercraft"
DST = Path(sys.argv[1]) if len(sys.argv) > 1 else Path.home() / ".config/omarchy/icons/squircle"
DST.mkdir(parents=True, exist_ok=True)

PALETTES = {
    "blue":     ("#4DB0FF", "#0A62D6"),
    "indigo":   ("#8A8CFF", "#4A3FD6"),
    "purple":   ("#D58CFF", "#8E3BCB"),
    "pink":     ("#FF7AA6", "#DB2463"),
    "red":      ("#FF7A6B", "#D9302A"),
    "orange":   ("#FFB547", "#EE6A0A"),
    "green":    ("#62E283", "#18A042"),
    "teal":     ("#5ED8EA", "#0B8FB0"),
    "graphite": ("#5E5E66", "#1C1C20"),
    "slate":    ("#A3AEBC", "#5A6676"),
}
EXPLICIT = {
    "folio": "blue", "omarchy-browser": "teal", "omarchy-terminal": "graphite",
    "omarchy-agent": "purple", "omacalc": "graphite", "omawrite": "orange",
    "cliamp": "red", "omarchy-game-vibes": "indigo", "foot": "graphite",
    "kitty": "graphite", "Alacritty": "graphite", "com.mitchellh.ghostty": "graphite",
    "btop": "green", "omaview": "pink", "plain": "slate", "omacut": "purple",
    "omasnap": "teal", "signed": "blue", "hype": "pink", "monologue": "red",
    "spotify-client": "green", "omarchy-spotify": "green", "whatsapp": "green",
    "firefox": "orange", "google-chrome": "blue", "chromium": "blue",
    "printer": "slate", "cups": "slate", "omarchy": "graphite",
}
ORDER = list(PALETTES)


def palette_for(name):
    if name in EXPLICIT:
        return PALETTES[EXPLICIT[name]]
    h = int(hashlib.md5(name.encode()).hexdigest(), 16)
    return PALETTES[ORDER[h % len(ORDER)]]


def shade(hex_color, f):
    """Darken toward black by factor f (0..1)."""
    r, g, b = (int(hex_color[i:i + 2], 16) for i in (1, 3, 5))
    return "#%02X%02X%02X" % tuple(round(c * (1 - f)) for c in (r, g, b))


def mix(a, b):
    ca = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    cb = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02X%02X%02X" % tuple(round(x * .35 + y * .65) for x, y in zip(ca, cb))


def squircle(cx, cy, r, n=5.0, steps=160):
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        c, s = math.cos(t), math.sin(t)
        x = cx + r * math.copysign(abs(c) ** (2 / n), c)
        y = cy + r * math.copysign(abs(s) ** (2 / n), s)
        pts.append(f"{x:.1f} {y:.1f}")
    return "M" + "L".join(pts) + "Z"


# The tile fills 206 of 256 px, as in macOS's icon grid (824 of 1024) and the
# WhiteSur set (make_whitesur.py): zml.dock-dots places its dots under icons of
# this size. The glyph is scaled to sit inside it.
TILE = squircle(256, 256, 206)


def wrap(name, text):
    top, bot = palette_for(name)
    flat = mix(top, bot)
    roles = {
        "icon_main": "#FFFFFF", "icon_main_end": "#FFFFFF", "icon_mark": "#FFFFFF",
        "icon_paper": "#FFFFFF", "icon_ink": shade(bot, 0.30),
        "icon_body": shade(bot, 0.35), "icon_edge": shade(bot, 0.50),
        "icon_shadow": flat,
        "icon_orange": "#FF9F0A", "icon_red": "#FF453A",
    }
    # Logo details drawn as a white group on a white shape become tile-colored cut-outs.
    if name != "slack": text = text.replace('<g fill="{{ icon_paper }}">', '<g fill="' + flat + '">')
    body = re.sub(r"\{\{\s*(icon_[a-z_]+)\s*\}\}", lambda m: roles.get(m.group(1), "#FFFFFF"), text)
    title = re.search(r"<title>.*?</title>", body, re.S)
    inner = re.search(r"<svg[^>]*>(.*)</svg>", body, re.S).group(1)
    inner = re.sub(r"<title>.*?</title>|<desc>.*?</desc>", "", inner, flags=re.S)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512">
  {title.group(0) if title else ''}
  <desc>Flat squircle tile with the Papercraft glyph in white.</desc>
  <path d="{TILE}" fill="{flat}"/>
  <g transform="translate(256 256) scale(0.6) translate(-256 -256)">{inner}</g>
</svg>
"""


count = 0
for src in sorted(SRC.glob("*.svg.tpl")):
    name = src.name[:-len(".svg.tpl")]
    out = DST / src.name
    text = src.read_text()
    out.write_text(text if name.endswith("-logo") else wrap(name, text))
    count += 1
print(f"wrote {count} icons to {DST}")
