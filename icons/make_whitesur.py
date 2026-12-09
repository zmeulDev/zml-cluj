#!/usr/bin/env python3
"""Build an Omarchy icon set that gives system apps WhiteSur (macOS Big Sur) icons.

Only Omarchy's own apps and system utilities (listed in SYSTEM below) are
replaced. Every other app (Chrome, Spotify, Discord, Slack...) is left out of
the set, so it keeps the icon its developer made.

The dock's Browser and Terminal launch the default browser and terminal, so they
get that app's own icon (e.g. Chrome's, foot's). Run this again after changing
the default browser or terminal.

Needs WhiteSur installed (https://github.com/vinceliuice/WhiteSur-icon-theme):
  ./install.sh -d ~/.local/share/icons
Usage: make_whitesur.py [output dir]   (default: ~/.config/omarchy/icons/whitesur)
Then:  omarchy icons set whitesur
"""
import base64, os, shutil, subprocess, sys
from pathlib import Path

HOME = Path.home()
DST = Path(sys.argv[1]) if len(sys.argv) > 1 else HOME / ".config/omarchy/icons/whitesur"

WHITESUR = None
for base in (HOME / ".local/share/icons", Path("/usr/share/icons")):
    if (base / "WhiteSur/apps/scalable").is_dir():
        WHITESUR = base / "WhiteSur/apps/scalable"
        break
if WHITESUR is None:
    sys.exit("WhiteSur icon theme not found in ~/.local/share/icons or /usr/share/icons")

# WhiteSur app tiles fill 224 of their 256 px canvas; other icons are fitted to the same.
TILE = 224

# System app icon name -> WhiteSur icons to try, in order.
SYSTEM = {
    "folio": ["org.gnome.Nautilus", "system-file-manager"],
    "plain": ["org.gnome.TextEditor", "accessories-text-editor"],
    "omawrite": ["accessories-text-editor"],
    "cliamp": ["rhythmbox"],
    "omacalc": ["accessories-calculator", "org.gnome.Calculator"],
    "omaview": ["org.gnome.Loupe", "image-viewer", "eog"],
    "omacut": ["org.kde.kdenlive", "kdenlive", "openshot"],
    "omasnap": ["org.gnome.Screenshot", "gnome-screenshot"],
    "signed": ["org.gnome.Papers", "org.gnome.Evince", "evince"],
    "hype": ["libreoffice-impress"],
    "monologue": ["audio-recorder", "org.gnome.SoundRecorder"],
    "omarchy-agent": ["gbrainy", "gnome-robots"],
    "omarchy-game-vibes": ["applications-games"],
    "disktree": ["baobab", "org.gnome.baobab"],
    "org.gnome.DiskUtility": ["gnome-disks", "org.gnome.DiskUtility"],
    "imv": ["image-viewer", "eog"],
    "printer": ["printer", "system-config-printer"],
    "cups": ["printer", "system-config-printer"],
}


def data_dirs():
    dirs = [os.environ.get("XDG_DATA_HOME", str(HOME / ".local/share"))]
    return dirs + os.environ.get("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(":")


def desktop_icon(entry):
    """Icon= of a desktop entry (e.g. google-chrome.desktop -> google-chrome)."""
    for d in data_dirs():
        f = Path(d) / "applications" / entry
        if f.is_file():
            for line in f.read_text(errors="ignore").splitlines():
                if line.startswith("Icon="):
                    return line[5:].strip()
    return None


def own_icon_file(name):
    """The app's own icon in hicolor or pixmaps: scalable SVG, else the largest PNG."""
    if os.path.isabs(name):
        return Path(name) if Path(name).is_file() else None
    best, best_size = None, -1
    for d in data_dirs():
        hicolor = Path(d) / "icons/hicolor"
        svg = hicolor / "scalable/apps" / f"{name}.svg"
        if svg.is_file() and not svg.is_symlink():
            return svg
        for png in hicolor.glob(f"*/apps/{name}.png"):
            dim = png.parent.parent.name.split("x")[0]
            size = int(dim) if dim.isdigit() else 0
            if size > best_size:
                best, best_size = png, size
    if best is None:
        for d in data_dirs():
            for ext in ("svg", "png"):
                pix = Path(d) / "pixmaps" / f"{name}.{ext}"
                if pix.is_file():
                    return pix
    return best


def default_browser():
    try:
        out = subprocess.run(["omarchy-cmd-default-browser"], capture_output=True, text=True, timeout=5).stdout
        return out.strip().splitlines()[0] if out.strip() else None
    except Exception:
        return None


def default_terminal():
    for f in (HOME / ".config/xdg-terminals.list", HOME / ".config/hyprland-xdg-terminals.list"):
        if f.exists():
            for line in f.read_text().splitlines():
                if line.strip() and not line.startswith("#"):
                    return line.strip()
    try:
        out = subprocess.run(["omarchy", "default", "terminal"], capture_output=True, text=True, timeout=5).stdout
        name = out.strip().splitlines()[0] if out.strip() else ""
    except Exception:
        name = ""
    return f"{name}.desktop" if name else None


def write_icon(name, src):
    """Put an app's own icon in the set at the same visible size as WhiteSur's tiles
    (224 of 256 px, centered), wrapped as a PNG inside an SVG (Omarchy sets hold SVGs).
    Needs rsvg-convert and ImageMagick; without them the icon is copied as it is."""
    tmp = DST / f".{name}.png"
    try:
        if src.suffix == ".svg":
            subprocess.run(["rsvg-convert", "-w", "512", "-h", "512", "-a", str(src), "-o", str(tmp)], check=True)
            render = tmp
        else:
            render = src
        size = 512 * TILE // 256
        subprocess.run(["magick", str(render), "-background", "none", "-trim", "+repage",
                        "-resize", f"{size}x{size}", "-gravity", "center", "-extent", "512x512",
                        f"PNG32:{tmp}"], check=True)
        src = tmp
    except (OSError, subprocess.CalledProcessError):
        if src.suffix == ".svg":
            shutil.copyfile(src, DST / f"{name}.svg")
            return
    if src.suffix == ".svg":
        shutil.copyfile(src, DST / f"{name}.svg")
    else:
        data = base64.b64encode(src.read_bytes()).decode()
        tmp.unlink(missing_ok=True)
        (DST / f"{name}.svg").write_text(
            '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
            'width="256" height="256" viewBox="0 0 256 256">'
            f'<image width="256" height="256" xlink:href="data:image/png;base64,{data}"/></svg>\n')


if DST.exists():
    shutil.rmtree(DST)
DST.mkdir(parents=True)

done = []
for name, candidates in SYSTEM.items():
    for c in candidates:
        f = WHITESUR / f"{c}.svg"
        if f.exists():
            shutil.copyfile(f.resolve(), DST / f"{name}.svg")
            done.append(name)
            break

# Browser and Terminal: the default app's own icon.
for name, entry in (("omarchy-browser", default_browser()), ("omarchy-terminal", default_terminal())):
    icon = desktop_icon(entry) if entry else None
    src = own_icon_file(icon) if icon and icon != name else None
    if src:
        write_icon(name, src)
        done.append(f"{name} ({icon}: {src})")

print(f"wrote {DST}: {len(done)} system icons; every other app keeps its own icon")
for d in done:
    print("  " + d)
