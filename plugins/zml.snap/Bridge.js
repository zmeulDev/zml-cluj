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
    // A window that was maximized (1) or fullscreen (2) goes back to that.
    var mode = saved.fullscreen === 1 ? "maximized" : saved.fullscreen === 2 ? "fullscreen" : ""
    if (mode) lines.push(dispatch("window.fullscreen({ mode = \"" + mode + "\", action = \"set\", " + t + " })"))
  }
  lines.push(dispatch("focus({ " + t + " })"))
  return lines.join("; ")
}

function buildCloseLua(address) {
  var t = target(address)
  return t ? dispatch("window.close({ " + t + " })") : ""
}

function cleanId(id) {
  return String(id === undefined || id === null ? "" : id).replace(/[^A-Za-z0-9_-]/g, "")
}

// Lua that removes the sensor: any sensor, or with `id` only the one that
// instance installed (on a reload the new copy installs before the old one
// is gone).
function unsensorLua(id) {
  var clean = cleanId(id)
  return [
    "do",
    "  local prev = _G.__zml_snap_sensor",
    "  if prev" + (clean ? " and prev.id == '" + clean + "'" : "") + " then",
    "    if prev.timer then pcall(function() prev.timer:set_enabled(false) end) end",
    "    for _, b in ipairs(prev.binds or {}) do pcall(function() b:unbind() end) end",
    "    if prev.sub then pcall(function() prev.sub:remove() end) end",
    "    if prev.keys then pcall(function() prev.keys:remove() end) end",
    "    _G.__zml_snap_sensor = nil",
    "  end",
    "end"
  ].join("\n")
}

// A drag sensor inside Hyprland. Hyprland gives no event for a window drag,
// and the titlebar (hyprbars) and Super+drag take the mouse button before any
// bind sees it. What every drag does give is window.active, once as it starts
// and once as it ends. So window.active (or a press the binds do see) arms the
// sensor; if the window then moves it is being dragged, and the next
// window.active (or release) ends the drag. While dragged near a monitor edge
// it reports where, as custom events:
//   zml_snap:edge:<addr>:<monitor>:<x>:<y>:<alt 0|1>  (local logical pixels)
//   zml_snap:away:<addr>
//   zml_snap:release:<addr>:<dragged 0|1>:<x>:<y>:<w>:<h>  (where and how big
//   the window was before; Hyprland shrinks one dragged past the screen's edge)
// The timer runs only while armed: 2 s after a click that isn't a drag, and
// at most 10 s without movement during one. Which zone that is, and when to
// show it, is decided in the shell (Zones.classifyPointer).
function buildSensorLua(opts) {
  var o = opts || {}
  var edge = Math.max(4, Math.min(64, int(o.edge !== undefined ? o.edge : 18)))
  return [
    unsensorLua(""),
    "do",
    "  local EDGE = " + edge,
    "  local IDLE_TICKS = 300",
    "  local ARM_TICKS = 60",
    "  local st = { id = '" + cleanId(o.id) + "', held = false, dragging = false, addr = nil, sx = 0, sy = 0, sw = 0, sh = 0, near = false, lx = -100, ly = -100, idle = 0, last = '', alt = false, sentAlt = false, binds = {} }",
    "  local function emit(msg) hl.dispatch(hl.dsp.event('zml_snap:' .. msg)) end",
    "  local function baseline(w)",
    "    st.addr = w.address; st.sx = w.at.x; st.sy = w.at.y; st.sw = w.size.x; st.sh = w.size.y",
    "    st.dragging = false; st.near = false; st.lx = -100; st.ly = -100",
    "  end",
    "  local function stop()",
    "    if st.near and st.addr then emit('away:' .. st.addr) end",
    "    st.held = false; st.dragging = false; st.near = false",
    "    if st.timer then st.timer:set_enabled(false) end",
    "  end",
    "  local function arm()",
    "    st.held = true; st.addr = nil; st.idle = 0; st.last = ''",
    "    local w = hl.get_active_window()",
    "    if w and w.at and w.size then baseline(w) end",
    "    st.timer:set_enabled(true)",
    "  end",
    "  local function release()",
    "    if not st.held then return end",
    "    if not st.addr then stop(); return end",
    "    local addr, dragged, sx, sy, sw, sh = st.addr, st.dragging, st.sx, st.sy, st.sw, st.sh",
    "    st.near = false",
    "    stop()",
    "    emit('release:' .. addr .. ':' .. (dragged and '1' or '0') .. ':' .. sx .. ':' .. sy .. ':' .. sw .. ':' .. sh)",
    "  end",
    "  local function tick()",
    "    if not st.held then return end",
    "    local c0 = hl.get_cursor_pos()",
    "    local w = hl.get_active_window()",
    "    local key = (c0 and (math.floor(c0.x) .. ',' .. math.floor(c0.y)) or '') .. '|' .. ((w and w.at) and (w.at.x .. ',' .. w.at.y) or '')",
    "    if key == st.last then st.idle = st.idle + 1 else st.idle = 0; st.last = key end",
    // Not a drag after all, or a release Hyprland never reported.
    "    if st.idle >= (st.dragging and IDLE_TICKS or ARM_TICKS) then st.addr = nil; stop(); return end",
    "    if not w or not w.at or not w.size or not w.floating or (w.fullscreen and w.fullscreen ~= 0) then",
    "      if st.near and st.addr then emit('away:' .. st.addr) end",
    "      st.near = false",
    "      return",
    "    end",
    "    if w.address ~= st.addr then",
    "      if st.dragging then release(); return end",
    "      baseline(w)",
    "      return",
    "    end",
    "    if math.abs(w.size.x - st.sw) > 2 or math.abs(w.size.y - st.sh) > 2 then",
    "      st.addr = nil; stop()",
    "      return",
    "    end",
    "    if not st.dragging then",
    "      if math.abs(w.at.x - st.sx) < 6 and math.abs(w.at.y - st.sy) < 6 then return end",
    "      st.dragging = true",
    "    end",
    "    local cur = c0",
    "    local mon = hl.get_monitor_at_cursor()",
    "    if not cur or not mon then return end",
    "    local scale = tonumber(mon.scale) or 1",
    "    if scale <= 0 then scale = 1 end",
    "    local mw = math.floor((tonumber(mon.width) or 0) / scale)",
    "    local mh = math.floor((tonumber(mon.height) or 0) / scale)",
    "    if (tonumber(mon.transform) or 0) % 2 == 1 then mw, mh = mh, mw end",
    "    local lx = math.floor(cur.x - (tonumber(mon.x) or 0))",
    "    local ly = math.floor(cur.y - (tonumber(mon.y) or 0))",
    "    local near = lx <= EDGE or ly <= EDGE or lx >= mw - 1 - EDGE or ly >= mh - 1 - EDGE",
    "    if near then",
    "      if not st.near or math.abs(lx - st.lx) >= 4 or math.abs(ly - st.ly) >= 4 or st.alt ~= st.sentAlt then",
    "        st.near = true; st.lx = lx; st.ly = ly; st.sentAlt = st.alt",
    "        emit('edge:' .. st.addr .. ':' .. tostring(mon.name) .. ':' .. lx .. ':' .. ly .. ':' .. (st.alt and '1' or '0'))",
    "      end",
    "    elseif st.near then",
    "      st.near = false",
    "      emit('away:' .. st.addr)",
    "    end",
    "  end",
    "  local function onActive()",
    "    if st.held and st.dragging then release() else arm() end",
    "  end",
    "  st.timer = hl.timer(tick, { timeout = 33, type = 'repeat' })",
    "  st.timer:set_enabled(false)",
    "  st.sub = hl.on('window.active', onActive)",
    "  local flags = { non_consuming = true, transparent = true, ignore_mods = true }",
    "  local up = { release = true, non_consuming = true, transparent = true, ignore_mods = true }",
    "  table.insert(st.binds, hl.bind('mouse:272', function() if not st.held then arm() end end, flags))",
    "  table.insert(st.binds, hl.bind('mouse:272', release, up))",
    // Alt: binds on the Alt keys don't fire, so the keyboard event is read
    // instead, for the two Alt key codes only (64 left, 108 right); nothing
    // about any other key is looked at or kept.
    "  st.keys = hl.on('input.keyboard.key', function(code, _, state)",
    "    if code == 64 or code == 108 then st.alt = state == 1 end",
    "  end)",
    "  _G.__zml_snap_sensor = st",
    "end"
  ].join("\n")
}

function buildUnsensorLua(id) {
  return unsensorLua(id)
}
