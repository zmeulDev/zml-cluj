-- zml-omarchy: loaded after Omarchy's toggles (which set the Glassy blur), so this wins.
-- One blur pass instead of two: looks nearly the same, about half the GPU cost.
if hl.get_config("decoration.blur.enabled") then
  hl.config({ decoration = { blur = { passes = 1, size = 5 } } })
end

-- Omarchy forces Chromium-based browsers to open tiled (apps/browser.lua), so on
-- a floating workspace Chrome first appeared full-screen and then shrank into a
-- floating window: a grey flash and a jump. Float it from its first frame at the
-- size and place the floating mode gives every other window.
hl.window_rule({
  name = "zml-browser-float-open",
  match = { tag = "chromium-based-browser" },
  float = true,
  size = "min(1100,monitor_w*0.64) min(760,monitor_h*0.68)",
  move = "(monitor_w-min(1100,monitor_w*0.64))/2 (monitor_h-min(760,monitor_h*0.68))/2",
})
