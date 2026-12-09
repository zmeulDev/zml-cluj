-- >>> zml-cluj >>>
-- Added by zml-cluj/install.sh; removed by zml-cluj/uninstall.sh.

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
-- <<< zml-cluj <<<
