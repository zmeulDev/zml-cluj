-- >>> zml-omarchy animations >>>
-- Snappier, macOS-like window animations (the lighter blur is in zml-perf.lua,
-- loaded after the toggles). Speed is in tenths of a second (2.2 = 220 ms).
hl.curve("macOut", { type = "bezier", points = { { 0.22, 1 }, { 0.36, 1 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 2.4, bezier = "macOut" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "macOut", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.0, bezier = "macOut", style = "popin 90%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.2, bezier = "macOut" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.2, bezier = "macOut" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.0, bezier = "macOut" })
hl.animation({ leaf = "border", enabled = true, speed = 2.5, bezier = "macOut" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.0, bezier = "macOut", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.0, bezier = "macOut", style = "fade" })
-- Notification Center's glass cards blur what's behind them; the QML slides
-- them in, so the compositor adds no animation of its own.
hl.layer_rule({ match = { namespace = "^zml-notification-center$" }, blur = true, ignore_alpha = 0.3, no_anim = true })
-- <<< zml-omarchy animations <<<
