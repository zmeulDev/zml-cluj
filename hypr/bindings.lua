-- >>> zml-omarchy >>>
-- Added by zml-omarchy/install.sh; removed by zml-omarchy/uninstall.sh.

-- No workspaces in use: drop the Super+number workspace bindings
-- (switch, move window, move window silently). Bar panels (Super+Ctrl+number)
-- and group windows (Super+Alt+number) are kept.
for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  hl.unbind("SUPER + " .. key)
  hl.unbind("SUPER + SHIFT + " .. key)
  hl.unbind("SUPER + SHIFT + ALT + " .. key)
end

-- macOS-style app switcher (zml.app-switcher plugin): hold Super, tap Tab to
-- cycle apps, release Super to switch. Replaces Next/Previous workspace.
o.rebind("SUPER + TAB", "App switcher", [[omarchy-shell -q shell summon zml.app-switcher '{"step":1}']])
o.rebind("SUPER + SHIFT + TAB", "App switcher (back)", [[omarchy-shell -q shell summon zml.app-switcher '{"step":-1}']])

-- macOS shortcuts (Super = Cmd).
-- Cmd+Space searches apps like Spotlight; the Omarchy menu moves to Cmd+Alt+Space.
o.rebind("SUPER + SPACE", "Apps", { ipc = "omarchy.dock.apps" })
o.rebind("SUPER + ALT + SPACE", "Omarchy menu", { menu = "root" })
-- Cmd+Shift+3 / 4 / 5: whole screen (saved), a region, the capture menu.
o.rebind("SUPER + SHIFT + code:12", "Screenshot of the screen", "omarchy-capture-screenshot fullscreen save")
o.rebind("SUPER + SHIFT + code:13", "Screenshot of a region", "omarchy-capture-screenshot region")
o.rebind("SUPER + SHIFT + code:14", "Capture menu", { menu = "capture" })
-- Ctrl+Cmd+Q locks, Cmd+H hides the app, Alt+Cmd+Esc force-quits.
o.rebind("SUPER + CTRL + Q", "Lock system", "omarchy-system-lock")
o.rebind("SUPER + H", "Hide app", "~/.local/share/zml-omarchy/hide-app.sh")
o.rebind("SUPER + ALT + ESCAPE", "Force quit", [[pid=$(hyprctl activewindow -j | jq -r '.pid // 0'); [ "$pid" -gt 1 ] 2>/dev/null && kill -9 "$pid"]])
-- <<< zml-omarchy <<<
