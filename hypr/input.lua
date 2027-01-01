-- >>> zml-omarchy mouse >>>
-- macOS-like mouse: classic scroll direction, adaptive pointer acceleration, and
-- click-to-focus where scrolling still reaches the window under the cursor.
-- The cursor never moves by itself: without no_warps, Hyprland warps it to the
-- center of the window that takes focus, e.g. after minimizing a window.
hl.config({
  input = {
    natural_scroll = false,
    accel_profile = "adaptive",
    follow_mouse = 2,
  },
  cursor = {
    no_warps = true,
  },
})
-- <<< zml-omarchy mouse <<<
