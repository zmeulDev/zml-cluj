-- >>> zml-omarchy dock >>>
-- When the monitor comes back (screen off while locked), check that the dock
-- came back too, and restart the shell once unlocked if it didn't.
hl.on("monitor.added", function()
  hl.exec_cmd(os.getenv("HOME") .. "/.local/share/zml-omarchy/dock-guard.sh")
end)
-- <<< zml-omarchy dock <<<
