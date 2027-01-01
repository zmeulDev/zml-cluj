-- >>> zml-omarchy snap >>>
-- Added by zml-omarchy/install.sh; removed by zml-omarchy/uninstall.sh.
-- macOS window tiling (zml.snap plugin). macOS uses Fn+Ctrl, which Linux
-- can't see, so these are Ctrl+Alt (Ctrl+Option), as in Rectangle on the Mac.
o.bind("CTRL + ALT + LEFT", "Tile window left", "omarchy-shell -q zml.snap tile left")
o.bind("CTRL + ALT + RIGHT", "Tile window right", "omarchy-shell -q zml.snap tile right")
o.bind("CTRL + ALT + UP", "Tile window top", "omarchy-shell -q zml.snap tile top")
o.bind("CTRL + ALT + DOWN", "Tile window bottom", "omarchy-shell -q zml.snap tile bottom")
o.bind("CTRL + ALT + F", "Fill the screen", "omarchy-shell -q zml.snap tile fill")
o.bind("CTRL + ALT + C", "Center window", "omarchy-shell -q zml.snap tile center")
o.bind("CTRL + ALT + SHIFT + LEFT", "Arrange left and right", "omarchy-shell -q zml.snap arrange left-right")
o.bind("CTRL + ALT + SHIFT + RIGHT", "Arrange right and left", "omarchy-shell -q zml.snap arrange right-left")
o.bind("CTRL + ALT + R", "Return to previous size", "omarchy-shell -q zml.snap restore")
-- <<< zml-omarchy snap <<<
