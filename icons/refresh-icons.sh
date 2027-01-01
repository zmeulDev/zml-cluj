#!/usr/bin/env bash
# zml-omarchy: redraw the WhiteSur icon set after an app is installed or removed,
# so a new app's icon is drawn at the same size as the rest (make_whitesur.py).
# Run by zml-omarchy-icons.service, which zml-omarchy-icons.path starts when an
# application directory changes.
set -euo pipefail

# An install writes its desktop entry and icons over a few seconds: wait for
# the rest, so one run covers the whole install.
sleep 10

# Only the WhiteSur set draws other apps' icons; the Squircle set redraws
# Omarchy's own, which an install doesn't change.
[[ $(omarchy-icons-current --id 2>/dev/null) == whitesur ]] || exit 0

python3 -I "$HOME/.local/share/zml-omarchy/make_whitesur.py" >/dev/null
omarchy icons set whitesur >/dev/null
