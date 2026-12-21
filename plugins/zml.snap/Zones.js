.pragma library

// Zone geometry for zml.snap: the usable part of a monitor, the rect of each
// zone in it, which zone the pointer is over at a monitor edge, and which
// windows an arrangement places. Pure functions, tested with node.

var ZONE_IDS = ["left", "right", "top", "bottom", "top-left", "top-right", "bottom-left", "bottom-right", "fill", "center"]

function num(v) {
  var n = Number(v)
  return isFinite(n) ? n : 0
}

// Logical size of a monitor: scale applied, width and height swapped when it
// is rotated a quarter turn.
function logicalSize(monitor) {
  var scale = num(monitor.scale) > 0 ? num(monitor.scale) : 1
  var w = Math.floor(num(monitor.width) / scale)
  var h = Math.floor(num(monitor.height) / scale)
  if (num(monitor.transform) % 2 === 1) return { width: h, height: w }
  return { width: w, height: h }
}

// The monitor minus Hyprland's reserved space (the bar), the dock at the
// bottom, and the outer gaps, in global logical coordinates.
function usableArea(monitor, dockHeight, gapsOut) {
  var size = logicalSize(monitor)
  var r = Array.isArray(monitor.reserved) ? monitor.reserved : [0, 0, 0, 0]
  var g = num(gapsOut)
  var x = num(monitor.x) + num(r[0]) + g
  var y = num(monitor.y) + num(r[1]) + g
  var width = size.width - num(r[0]) - num(r[2]) - 2 * g
  var height = size.height - num(r[1]) - num(r[3]) - num(dockHeight) - 2 * g
  return { x: Math.floor(x), y: Math.floor(y), width: Math.max(0, Math.floor(width)), height: Math.max(0, Math.floor(height)) }
}

// Splits a length in two with a gap between: [first, second offset, second].
function split(length, gap) {
  var first = Math.floor((length - gap) / 2)
  return [first, first + gap, length - gap - first]
}

function zoneRect(zoneId, area, gap, current) {
  var g = num(gap)
  var h = split(area.width, g)
  var v = split(area.height, g)
  var left = { x: area.x, width: h[0] }
  var right = { x: area.x + h[1], width: h[2] }
  var top = { y: area.y, height: v[0] }
  var bottom = { y: area.y + v[1], height: v[2] }
  var full = { x: area.x, width: area.width }
  var tall = { y: area.y, height: area.height }

  function rect(cols, rows) {
    return { x: cols.x, y: rows.y, width: cols.width, height: rows.height }
  }

  switch (zoneId) {
  case "left": return rect(left, tall)
  case "right": return rect(right, tall)
  case "top": return rect(full, top)
  case "bottom": return rect(full, bottom)
  case "top-left": return rect(left, top)
  case "top-right": return rect(right, top)
  case "bottom-left": return rect(left, bottom)
  case "bottom-right": return rect(right, bottom)
  case "fill": return rect(full, tall)
  case "center":
    var w = Math.min(area.width, Math.floor(num(current && current.width)) || area.width)
    var hh = Math.min(area.height, Math.floor(num(current && current.height)) || area.height)
    return {
      x: area.x + Math.floor((area.width - w) / 2),
      y: area.y + Math.floor((area.height - hh) / 2),
      width: w,
      height: hh
    }
  }
  return null
}

// Which zone the pointer is over, from its position local to the monitor (in
// logical pixels). "" away from the edges and along the bottom edge, where the
// dock is.
function classifyPointer(lx, ly, width, height, opts) {
  var o = opts || {}
  var edge = o.edge !== undefined ? num(o.edge) : 18
  var corner = Math.min(o.corner !== undefined ? num(o.corner) : 120, Math.floor(Math.min(width, height) / 3))
  var nearL = lx <= edge
  var nearR = lx >= width - 1 - edge
  var nearT = ly <= edge
  var nearB = ly >= height - 1 - edge
  var inTop = ly <= corner
  var inBottom = ly >= height - 1 - corner
  var inLeft = lx <= corner
  var inRight = lx >= width - 1 - corner

  if ((nearL && inTop) || (nearT && inLeft)) return "top-left"
  if ((nearR && inTop) || (nearT && inRight)) return "top-right"
  if ((nearL && inBottom) || (nearB && inLeft)) return "bottom-left"
  if ((nearR && inBottom) || (nearB && inRight)) return "bottom-right"
  if (nearL) return "left"
  if (nearR) return "right"
  if (nearT) return "fill"
  return ""
}

function arrangeZones(kind) {
  switch (kind) {
  case "left-right": return ["left", "right"]
  case "right-left": return ["right", "left"]
  case "top-bottom": return ["top", "bottom"]
  case "quarters": return ["top-left", "top-right", "bottom-left", "bottom-right"]
  }
  return []
}

// A window that can be placed: mapped, shown and on a normal workspace. A
// minimized window sits on Omarchy's special:minimized workspace; the tag
// Omarchy gives it stays after the dock brings it back, so it can't be used.
function isUsable(client) {
  if (!client || client.hidden || client.mapped === false) return false
  var ws = client.workspace ? String(client.workspace.name || "") : ""
  return ws.indexOf("special:") !== 0
}

// The active window, then the windows used before it on the same workspace
// and monitor, most recent first; minimized and hidden ones are skipped.
function arrangeTargets(clients, activeAddress, count) {
  var list = Array.isArray(clients) ? clients : []
  var active = null
  for (var i = 0; i < list.length; i++) {
    if (list[i] && list[i].address === activeAddress) active = list[i]
  }
  if (!isUsable(active)) return []
  var wsId = active.workspace ? active.workspace.id : null
  var others = list.filter(function(c) {
    return c && c !== active && isUsable(c)
      && c.workspace && c.workspace.id === wsId && c.monitor === active.monitor
  })
  others.sort(function(a, b) { return num(a.focusHistoryID) - num(b.focusHistoryID) })
  var result = [active.address]
  for (var j = 0; j < others.length && result.length < count; j++) result.push(others[j].address)
  return result.slice(0, Math.max(0, count))
}

// Browsers that Omarchy leaves to draw their own frame (o.chromium_browsers in
// Omarchy's hypr/helpers.lua).
var SELF_FRAMED_RE = /^((google-)?[cC]hrom(e|ium)|[bB]rave-(browser|origin)|[mM]icrosoft-edge|Vivaldi-stable|helium)$/

// Whether Omarchy's titlebar sits above this window.
// Windows Omarchy never gives a titlebar (its hyprbars:no_bar rules in
// workspace-modes.lua). A Chromium browser gets one only when it is set to
// use the system title bar (Omarchy's no_bar = "csd"); Hyprland doesn't say
// which, so `systemBar` lists the browsers whose settings say so (by class,
// lower case), as Service.qml reads them.
var NO_BAR_CLASS_RE = /^WebcamOverlay-(small|medium|large)$/

function hasTitlebar(client, systemBar) {
  if (client && NO_BAR_CLASS_RE.test(String(client.class || ""))) return false
  if (client && String(client.class) === "Hermes" && String(client.title) === "Hermes HUD") return false
  var tags = client && Array.isArray(client.tags) ? client.tags : []
  var tagged = false
  for (var i = 0; i < tags.length; i++) {
    var tag = String(tags[i])
    if (tag === "pip" || tag === "pip*") return false
    if (tag.indexOf("omarchy-titlebar") === 0) tagged = true
  }
  if (!tagged) return false
  var cls = String(client.class || "")
  if (!SELF_FRAMED_RE.test(cls)) return true
  return Array.isArray(systemBar) && systemBar.indexOf(cls.toLowerCase()) >= 0
}

// A rect moved, not resized, so it stays inside the area (to the left or top
// edge when it is larger than the area).
function clampRect(rect, area) {
  var x = Math.max(area.x, Math.min(rect.x, area.x + area.width - rect.width))
  var y = Math.max(area.y, Math.min(rect.y, area.y + area.height - rect.height))
  return { x: x, y: y, width: rect.width, height: rect.height }
}

// The window's own rect inside a zone: the titlebar is drawn above the
// window, so the window starts lower and is shorter by that much.
function windowRect(zone, titlebarHeight) {
  var tb = Math.max(0, Math.floor(num(titlebarHeight)))
  return { x: zone.x, y: zone.y + tb, width: zone.width, height: Math.max(0, zone.height - tb) }
}
