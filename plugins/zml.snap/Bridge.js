.pragma library

// Lua for Hyprland's `hyprctl eval`, built by zml.snap. Window addresses are
// checked before they go into the Lua, so nothing else can be run through them.
//
// The address check and the drag sensor follow omarchy-snap's HyprlandBridge.js:
// Copyright (c) 2026 Pedro Barcellos, MIT License
// (https://github.com/barcellos-pedro/omarchy-snap/blob/main/LICENSE).

var ADDRESS_RE = /^0x[0-9a-f]+$/

function normalizeAddress(addr) {
  var raw = String(addr === undefined || addr === null ? "" : addr).trim().toLowerCase()
  if (raw.indexOf("0x") !== 0 && /^[0-9a-f]+$/.test(raw)) raw = "0x" + raw
  return ADDRESS_RE.test(raw) ? raw : ""
}

function int(v) {
  var n = Math.round(Number(v))
  return isFinite(n) ? n : 0
}

function target(address) {
  var norm = normalizeAddress(address)
  return norm ? "window = \"address:" + norm + "\"" : ""
}

function dispatch(call) {
  return "hl.dispatch(hl.dsp." + call + ")"
}

function resizeMove(t, size, at) {
  return [
    dispatch("window.resize({ x = " + int(size[0]) + ", y = " + int(size[1]) + ", relative = false, " + t + " })"),
    dispatch("window.move({ x = " + int(at[0]) + ", y = " + int(at[1]) + ", relative = false, " + t + " })")
  ]
}

// Out of maximized and fullscreen first (or the resize does nothing), floated,
// sized, moved, raised and focused.
function buildPlaceLua(address, rect) {
  var t = target(address)
  if (!t || !rect) return ""
  var lines = [
    dispatch("window.fullscreen({ mode = \"maximized\", action = \"unset\", " + t + " })"),
    dispatch("window.fullscreen({ mode = \"fullscreen\", action = \"unset\", " + t + " })"),
    dispatch("window.float({ action = \"on\", " + t + " })")
  ].concat(resizeMove(t, [rect.width, rect.height], [rect.x, rect.y]))
  lines.push(dispatch("window.alter_zorder({ mode = \"top\", " + t + " })"))
  lines.push(dispatch("focus({ " + t + " })"))
  return lines.join("; ")
}

// Back to the state before the first tile: tiled again, or the old size, at
// `at` when given (where a drag dropped it) or else at the old place.
function buildRestoreLua(address, saved, at) {
  var t = target(address)
  if (!t || !saved) return ""
  var lines
  if (saved.tiled) {
    lines = [dispatch("window.float({ action = \"off\", " + t + " })")]
  } else {
    lines = resizeMove(t, saved.size || [0, 0], at || saved.at || [0, 0])
  }
  lines.push(dispatch("focus({ " + t + " })"))
  return lines.join("; ")
}

function buildCloseLua(address) {
  var t = target(address)
  return t ? dispatch("window.close({ " + t + " })") : ""
}

function buildSensorLua(opts) {
  return ""
}

function buildUnsensorLua() {
  return ""
}
