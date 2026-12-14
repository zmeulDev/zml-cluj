#!/usr/bin/env python3
"""Turn gesture mode for the MX Master 3S gesture button on or off in Solaar's
saved settings (~/.config/solaar/config.yaml), for every MX Master 3S Solaar
knows and, through an entry with no serial number, for any it meets later.

Usage: mx-master.py on|off   (stop Solaar first: it rewrites the file on exit)
"""
import os
import sys

import yaml  # python-yaml, a dependency of solaar

MODEL_ID = "B03400000000"  # MX Master 3S
GESTURE_BUTTON = 195       # "Mouse Gesture Button"
MOUSE_GESTURES = 2         # divert-keys value: Regular 0, Diverted 1, Mouse Gestures 2

if len(sys.argv) != 2 or sys.argv[1] not in ("on", "off"):
    sys.exit(__doc__.strip().splitlines()[-1])
on = sys.argv[1] == "on"

path = os.path.expanduser("~/.config/solaar/config.yaml")
try:
    with open(path) as f:
        config = yaml.safe_load(f) or []
except FileNotFoundError:
    config = []
if not config or not isinstance(config[0], str):
    # Solaar expects its version first and ignores the file without it.
    try:
        from solaar import __version__ as version
    except ImportError:
        version = "0"
    config.insert(0, version)


def mx_master(entry):
    return isinstance(entry, dict) and entry.get("_modelId") == MODEL_ID


def generic(entry):
    return mx_master(entry) and not any(entry.get(k) for k in ("_wpid", "_serial", "_unitId"))


config = [e for e in config if not generic(e)]
for entry in filter(mx_master, config):
    divert = entry.get("divert-keys") or {}
    divert[GESTURE_BUTTON] = MOUSE_GESTURES if on else 0
    entry["divert-keys"] = divert
if on:
    config.append({"_NAME": "MX Master 3S", "_modelId": MODEL_ID, "divert-keys": {GESTURE_BUTTON: MOUSE_GESTURES}})

os.makedirs(os.path.dirname(path), exist_ok=True)
with open(path, "w") as f:
    yaml.safe_dump(config, f, default_flow_style=None, width=150, sort_keys=False)
