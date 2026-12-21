.pragma library

// What zml.snap remembers about each window it tiled: the state it had before
// (floating at a place and size, or tiled by Hyprland) and the rect it was put
// in. Every function returns a new object.

function empty() {
  return {}
}

function copy(mem) {
  var next = {}
  for (var key in mem) next[key] = mem[key]
  return next
}

// A window tiled again keeps the state from before its first tile, unless it
// was resized by hand since (`client` is the window as it is now): then it no
// longer counts as tiled, and its new size is the one to go back to.
function remember(mem, address, saved, placed, client) {
  var next = copy(mem || {})
  var old = lookup(mem, address, client)
  next[address] = { saved: old ? old.saved : saved, placed: placed }
  return next
}

// The entry for a window, or null when there is none or the window no longer
// has the size it was given (it was resized by hand).
function lookup(mem, address, client) {
  var entry = mem ? mem[address] : null
  if (!entry) return null
  var size = client && Array.isArray(client.size) ? client.size : null
  if (!size) return null
  if (Math.abs(size[0] - entry.placed.width) > 2 || Math.abs(size[1] - entry.placed.height) > 2) return null
  return entry
}

function forget(mem, address) {
  var next = copy(mem || {})
  delete next[address]
  return next
}
