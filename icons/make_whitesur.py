#!/usr/bin/env python3
"""Build an Omarchy icon set that gives system apps WhiteSur (macOS Big Sur) icons.

Omarchy's own apps and system utilities (listed in SYSTEM below) get WhiteSur's
icons. Every other app (Chrome, Spotify, Discord, Slack...) keeps the icon its
developer made.

Every icon, WhiteSur's or the app's own, is drawn at the same visible size:
SIZE of 256 px, centered, as in macOS's icon grid (824 of 1024). Icons that
filled their whole box (Chrome's circle, Google Photos' pinwheel) no longer
reach the dock's shelf, which leaves room for the open-app dots under them.

The dock's Browser and Terminal launch the default browser and terminal, so they
get that app's own icon (e.g. Chrome's, foot's). Run this again after changing
the default browser or terminal, or after installing an app.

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

# The visible size of every icon in the set, of its 256 px canvas: macOS's icon
# grid (824 of 1024). zml.dock-dots places its dots under icons of this size.
SIZE = 206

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
    """Put an icon in the set at SIZE of 256 px, centered, measured on its opaque
    part (a faint drop shadow doesn't count), wrapped as a PNG inside an SVG
    (Omarchy sets hold SVGs). Needs rsvg-convert and ImageMagick; without them
    the icon is copied as it is."""
    tmp = DST / f".{name}.png"
    try:
        if src.suffix == ".svg":
            subprocess.run(["rsvg-convert", "-w", "512", "-h", "512", "-a", str(src), "-o", str(tmp)],
                           check=True, capture_output=True)
        else:
            subprocess.run(["magick", str(src), "-background", "none", "-resize", "512x512",
                            "-gravity", "center", "-extent", "512x512", f"PNG32:{tmp}"],
                           check=True, capture_output=True)
        box = subprocess.run(["magick", str(tmp), "-alpha", "extract", "-threshold", "50%",
                              "-format", "%@", "info:"], check=True, capture_output=True, text=True).stdout.strip()
        size = 512 * SIZE // 256
        subprocess.run(["magick", str(tmp), "-crop", box, "+repage", "-background", "none",
                        "-resize", f"{size}x{size}", "-gravity", "center", "-extent", "512x512",
                        f"PNG32:{tmp}"], check=True, capture_output=True)
    except (OSError, subprocess.CalledProcessError):
        tmp.unlink(missing_ok=True)
        if src.suffix == ".svg":
            shutil.copyfile(src, DST / f"{name}.svg")
            return
        tmp = src
    data = base64.b64encode(tmp.read_bytes()).decode()
    if tmp != src:
        tmp.unlink()
    (DST / f"{name}.svg").write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
        'width="256" height="256" viewBox="0 0 256 256">'
        f'<image width="256" height="256" xlink:href="data:image/png;base64,{data}"/></svg>\n')


# --- Every other app: the icon the shell shows today, found the way it finds it
# (AppLibrary.qml's icon index): the XDG icon dirs in order, apps and devices,
# SVG before PNG, hicolor and Adwaita before other themes, then pixmaps.
SET_LINKS = HOME / ".local/state/omarchy/current/icons"


def icon_index():
    dirs = [HOME / ".icons"] + [Path(d) / "icons" for d in data_dirs()]
    best = {}
    for rank, base in enumerate(dirs):
        if not base.is_dir():
            continue
        for root, _, files in os.walk(base, followlinks=True):
            if "/apps" not in root and "/devices" not in root:
                continue
            tier = 0 if any(t in root for t in ("/hicolor/", "/Adwaita/", "/AdwaitaLegacy/")) else 1
            for f in files:
                if not f.endswith((".svg", ".png")):
                    continue
                path = Path(root) / f
                # The set's own icons, linked from an earlier run, are not a source.
                if path.is_symlink() and str(path.resolve()).startswith(str(SET_LINKS)):
                    continue
                name, svg = f[:-4], f.endswith(".svg")
                size = 0
                if not svg:
                    dim = Path(root).parent.name.split("x")[0]
                    size = int(dim) if dim.isdigit() else 0
                key = (rank, 0 if svg else 1, tier, -size)
                old = best.get(name)
                # An earlier dir wins, except that any SVG beats a PNG.
                if old is None or (svg and old[0][1] == 1) or (key[0] == old[0][0] and key < old[0]):
                    best[name] = (key, path)
    for pix in sorted(Path("/usr/share/pixmaps").glob("*")):
        if pix.suffix in (".svg", ".png") and pix.stem not in best:
            best[pix.stem] = ((99,), pix)
    return {name: path for name, (_, path) in best.items()}


def visible_app_icons():
    """Icon= of every app the launcher and dock can show."""
    seen, icons = set(), set()
    for d in data_dirs():
        for f in sorted((Path(d) / "applications").glob("*.desktop")):
            if f.name in seen:
                continue
            seen.add(f.name)
            fields = {}
            in_entry = False
            for line in f.read_text(errors="ignore").splitlines():
                if line.startswith("["):
                    in_entry = line.strip() == "[Desktop Entry]"
                elif in_entry and "=" in line:
                    k, v = line.split("=", 1)
                    fields.setdefault(k.strip(), v.strip())
            if fields.get("Type") != "Application" or fields.get("NoDisplay") == "true" or fields.get("Hidden") == "true":
                continue
            if fields.get("Icon"):
                icons.add(fields["Icon"])
    return icons


if DST.exists():
    shutil.rmtree(DST)
DST.mkdir(parents=True)

done = []
for name, candidates in SYSTEM.items():
    for c in candidates:
        f = WHITESUR / f"{c}.svg"
        if f.exists():
            write_icon(name, f.resolve())
            done.append(name)
            break

# Browser and Terminal: the default app's own icon.
for name, entry in (("omarchy-browser", default_browser()), ("omarchy-terminal", default_terminal())):
    icon = desktop_icon(entry) if entry else None
    src = own_icon_file(icon) if icon and icon != name else None
    if src:
        write_icon(name, src)
        done.append(f"{name} ({icon}: {src})")

index = icon_index()
others = 0
for icon in sorted(visible_app_icons()):
    if os.path.isabs(icon):
        continue
    name = icon[:-4] if icon.endswith((".svg", ".png")) else icon
    if (DST / f"{name}.svg").exists() or name not in index:
        continue
    write_icon(name, index[name])
    others += 1

print(f"wrote {DST}: {len(done)} system icons, {others} apps' own icons, all at {SIZE} of 256 px")
for d in done:
    print("  " + d)
