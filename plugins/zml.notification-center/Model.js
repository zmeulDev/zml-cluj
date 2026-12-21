.pragma library

// The logic of zml.notification-center: reading Omarchy's notification files,
// the plugin's own copy (macOS keeps a notification until you clear it, while
// Omarchy drops history after 24 hours), which rows show, how they group, how
// old they read, and what a click on one does. Pure functions, tested with node.

var KEEP_LIMIT = 100
var MAX_TEXT = 2000000
var KEY_RE = /^[A-Za-z0-9_-]{1,120}$/

function validRow(r) {
  return !!r && typeof r === "object" && !Array.isArray(r)
    && typeof r.key === "string" && KEY_RE.test(r.key)
    && typeof r.ts === "number" && isFinite(r.ts)
}

function rowsFrom(list) {
  var out = []
  if (!Array.isArray(list)) return out
  for (var i = 0; i < list.length && out.length < KEEP_LIMIT; i++)
    if (validRow(list[i])) out.push(list[i])
  return out
}

function parseJson(text) {
  if (typeof text !== "string" || text.length > MAX_TEXT) return null
  try { return JSON.parse(text) } catch (e) { return null }
}

// Omarchy's history.json or live.json: a JSON array of rows.
function parseRows(text) {
  return rowsFrom(parseJson(text))
}

// The plugin's state file: { version, kept: [rows], cleared: { key: ts } }.
function parseState(text) {
  var data = parseJson(text)
  var state = { kept: [], cleared: {} }
  if (!data || typeof data !== "object" || Array.isArray(data)) return state
  state.kept = rowsFrom(data.kept)
  var c = data.cleared
  if (c && typeof c === "object" && !Array.isArray(c)) {
    for (var key in c)
      if (KEY_RE.test(key) && typeof c[key] === "number" && isFinite(c[key])) state.cleared[key] = c[key]
  }
  return state
}

function byNewest(a, b) { return b.ts - a.ts }

// Folds Omarchy's current files into the kept copy. Live rows are the
// freshest, then history, then what was kept. A cleared key is remembered
// only while Omarchy's files still hold it, so it can't come back from them.
function merge(state, live, history) {
  var seen = {}
  var rows = []
  var sources = [live || [], history || [], (state && state.kept) || []]
  var cleared = (state && state.cleared) || {}
  for (var s = 0; s < sources.length; s++) {
    for (var i = 0; i < sources[s].length; i++) {
      var r = sources[s][i]
      if (!validRow(r) || seen[r.key]) continue
      seen[r.key] = true
      if (!(r.key in cleared)) rows.push(r)
    }
  }
  rows.sort(byNewest)
  var present = {}
  for (s = 0; s < 2; s++)
    for (i = 0; i < sources[s].length; i++) if (sources[s][i]) present[sources[s][i].key] = true
  var keptCleared = {}
  for (var key in cleared) if (present[key]) keptCleared[key] = cleared[key]
  return { kept: rows.slice(0, KEEP_LIMIT), cleared: keptCleared }
}

function clear(state, keys, now) {
  var gone = {}
  var cleared = {}
  for (var key in state.cleared) cleared[key] = state.cleared[key]
  for (var i = 0; i < keys.length; i++) {
    if (!KEY_RE.test(String(keys[i]))) continue
    gone[keys[i]] = true
    cleared[keys[i]] = now
  }
  return {
    kept: state.kept.filter(function (r) { return !gone[r.key] }),
    cleared: cleared
  }
}

function text(v) { return typeof v === "string" ? v.trim() : "" }

// Omarchy's own short confirmations (glyph toasts) and banners the user
// already clicked or closed don't belong in Notification Center.
function visible(rows) {
  return rows.filter(function (r) {
    if (text(r.groupKey).indexOf("toast:") === 0) return false
    if (!text(r.summary) && !text(r.body)) return false
    return r.closed_reason !== "activated" && r.closed_reason !== "dismissed"
  })
}

// One group per app, case-insensitive; a row with no app stands alone.
function groups(rows) {
  var sorted = rows.slice().sort(byNewest)
  var index = {}
  var out = []
  for (var i = 0; i < sorted.length; i++) {
    var r = sorted[i]
    var app = text(r.app)
    var id = app ? "app:" + app.toLowerCase() : "key:" + r.key
    if (!(id in index)) {
      index[id] = out.length
      out.push({ id: id, app: app, rows: [] })
    }
    out[index[id]].rows.push(r)
  }
  return out
}
