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
// has the size it was given (it was resized by hand). The size it was given is
// the one Hyprland settled on (settle), which is larger than the zone for an
// app that has a minimum size.
function lookup(mem, address, client) {
  var entry = mem ? mem[address] : null
  if (!entry) return null
  var size = client && Array.isArray(client.size) ? client.size : null
  if (!size) return null
  var given = entry.actual || [entry.placed.width, entry.placed.height]
  if (Math.abs(size[0] - given[0]) > 2 || Math.abs(size[1] - given[1]) > 2) return null
  return entry
}

// Records the size the window actually took in its zone.
function settle(mem, address, size) {
  var entry = mem ? mem[address] : null
  if (!entry) return mem || {}
  var next = copy(mem)
  next[address] = { saved: entry.saved, placed: entry.placed, actual: size }
  return next
}

function forget(mem, address) {
  var next = copy(mem || {})
  delete next[address]
  return next
}
