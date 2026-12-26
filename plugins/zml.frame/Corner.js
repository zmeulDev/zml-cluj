.pragma library

// Geometry for zml.frame: the black area outside a rounded screen
// corner. Apple rounds with "continuous" corners, a superellipse that eases
// into the straight edge instead of a circular arc meeting it at a kink.
// Also whether a fullscreen window covers the screen, which hides them.
// Pure functions, tested with node.

var EXTENT = 15     // px from the screen corner to where the curve meets the edge
var SEGMENTS = 32   // straight pieces the curve is drawn with
var EXPONENT = 5    // 2 is a circle; higher is squarer and smoother at the edges

function num(v) {
  var n = Number(v)
  return isFinite(n) ? n : 0
}

// The top-left corner's filled shape: the screen corner, then along the top
// edge to the curve, then down the curve to the left edge. Closing the path
// goes back to (0, 0).
function cornerPoints(extent, segments, exponent) {
  var e = num(extent)
  var s = Math.max(1, Math.floor(num(segments)))
  var p = num(exponent) > 0 ? num(exponent) : 2
  if (e <= 0) return []
  // The ends sit exactly on the edges (cos(pi/2) is not quite 0 in floating
  // point), so no hairline is left between the curve and the screen edge.
  var points = [{ x: 0, y: 0 }, { x: e, y: 0 }]
  for (var i = s - 1; i > 0; i--) {
    var t = (Math.PI / 2) * i / s
    var c = Math.pow(Math.max(0, Math.cos(t)), 2 / p)
    var n = Math.pow(Math.max(0, Math.sin(t)), 2 / p)
    points.push({ x: e - e * c, y: e - e * n })
  }
  points.push({ x: 0, y: e })
  return points
}

// The same shape for the top-right corner of a screen `width` wide.
function mirrorX(points, width) {
  var w = num(width)
  return points.map(function (pt) { return { x: w - pt.x, y: pt.y } })
}

// Whether a real fullscreen window covers the screen, so the corners step
// aside. Same rule as Omarchy's bar (BarModel.fullscreenOn): Hyprland's
// hasFullscreen is also true for maximized windows, so only fullscreen mode
// bit 2 counts, the window must cover the whole screen (a scrolled-off column
// doesn't), and an open special workspace is checked instead of the normal one.
function coveredByFullscreen(toplevels, workspaceId, hasFullscreen, specialName, screen) {
  if (!specialName && !hasFullscreen) return false
  var list = toplevels || []
  for (var i = 0; i < list.length; i++) {
    var t = list[i]
    if (!t || !t.workspace) continue
    if (specialName) {
      if (t.workspace.name !== specialName) continue
    } else if (t.workspace.id !== workspaceId) continue
    var ipc = t.lastIpcObject
    if (!ipc || (Number(ipc.fullscreen) & 2) === 0 || !ipc.at || !ipc.size) continue
    // IPC geometry rounds logical pixels at fractional scales.
    if (ipc.at[0] <= screen.x + 1 && ipc.at[1] <= screen.y + 1
        && ipc.at[0] + ipc.size[0] >= screen.x + screen.width - 1
        && ipc.at[1] + ipc.size[1] >= screen.y + screen.height - 1) return true
  }
  return false
}
