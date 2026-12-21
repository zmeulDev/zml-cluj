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
// freshest, then history, then what was kept. A cleared key hides its row
// unless Omarchy has since replaced that notification (a newer ts under the
// same key). It is remembered while Omarchy still holds the row, and for
// CLEAR_MEMORY seconds in any case: Omarchy keeps history 24 hours, and its
// files can load after the state file or be briefly unreadable.
var CLEAR_MEMORY = 2 * 86400

function merge(state, live, history, now) {
  var seen = {}
  var rows = []
  var sources = [live || [], history || [], (state && state.kept) || []]
  var cleared = (state && state.cleared) || {}
  var t = Number(now) || 0
  var keptCleared = {}
  for (var s = 0; s < sources.length; s++) {
    for (var i = 0; i < sources[s].length; i++) {
      var r = sources[s][i]
      if (!validRow(r) || seen[r.key]) continue
      seen[r.key] = true
      if (r.key in cleared && cleared[r.key] >= r.ts) {
        if (s < 2) keptCleared[r.key] = cleared[r.key]
      } else {
        rows.push(r)
      }
    }
  }
  rows.sort(byNewest)
  for (var key in cleared)
    if (!(key in keptCleared) && !seen[key] && t - cleared[key] < CLEAR_MEMORY) keptCleared[key] = cleared[key]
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

// How old a notification reads, as macOS words it. QML turns the kind into
// text in the user's language.
function startOfDay(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime() / 1000 }

function relativeTime(ts, now, nowDate) {
  var age = now - ts
  if (age < 60) return { kind: "now", value: 0 }
  if (age < 3600) return { kind: "minutes", value: Math.floor(age / 60) }
  var today = startOfDay(nowDate)
  if (ts >= today) return { kind: "hours", value: Math.max(1, Math.floor(age / 3600)) }
  var then = new Date(ts * 1000)
  var yesterday = startOfDay(new Date(nowDate.getFullYear(), nowDate.getMonth(), nowDate.getDate() - 1))
  if (ts >= yesterday) return { kind: "yesterday", value: 0 }
  var weekAgo = startOfDay(new Date(nowDate.getFullYear(), nowDate.getMonth(), nowDate.getDate() - 6))
  if (ts >= weekAgo) return { kind: "weekday", value: then.getDay() }
  return { kind: "date", value: ts }
}

// The same rules as Omarchy's Security.parseExecArgv: a JSON array of 1 to 32
// strings, none longer than 4096 or holding a NUL, the program not starting
// with a dash. Never re-parsed as a shell string.
function parseExecArgv(value) {
  var parsed = value
  if (!Array.isArray(value)) {
    var t = String(value || "")
    if (!t || t.length > 65536) return null
    try { parsed = JSON.parse(t) } catch (e) { return null }
  }
  if (!Array.isArray(parsed) || parsed.length === 0 || parsed.length > 32) return null
  for (var i = 0; i < parsed.length; i++)
    if (typeof parsed[i] !== "string" || parsed[i].length > 4096 || parsed[i].indexOf("\u0000") >= 0) return null
  if (!parsed[0] || parsed[0].charAt(0) === "-") return null
  return parsed.slice()
}

// A screenshot notification from omasnap carries an "xdg-open <png>" action.
function screenshotImage(row) {
  if (!row || row.app !== "omasnap" || typeof row.execActions !== "string" || row.execActions.length > 8192) return ""
  var list
  try { list = JSON.parse(row.execActions) } catch (e) { return "" }
  if (!Array.isArray(list)) return ""
  for (var i = 0; i < list.length; i++) {
    var argv = list[i] && list[i].argv
    if (Array.isArray(argv) && argv.length === 2 && argv[0] === "xdg-open" && typeof argv[1] === "string"
        && argv[1].length <= 1024 && /^\/[^\x00-\x1f\x7f]*\.png$/i.test(argv[1])) return argv[1]
  }
  return ""
}

function hostOf(source) {
  var s = text(source).toLowerCase()
  return s.length <= 253 && /^[a-z0-9-]+(\.[a-z0-9-]+)+$/.test(s) ? s : ""
}

// What a click does, in the order Omarchy uses when its own toast is clicked.
// windows: [{ address, pid, wmClass, focusOrder }], lower focusOrder = more recent.
function clickAction(row, windows) {
  row = row || {}
  windows = windows || []
  var argv = parseExecArgv(row.execArgv)
  if (argv) return { kind: "exec", argv: argv }
  var image = screenshotImage(row)
  if (image) return { kind: "open", path: image }
  var pid = Number(row.senderPid || 0)
  var i
  if (pid) for (i = 0; i < windows.length; i++) if (windows[i].pid === pid) return { kind: "focus", address: windows[i].address }
  var names = [text(row.source).toLowerCase(), text(row.app).toLowerCase()]
  var best = null
  for (var n = 0; n < names.length && !best; n++) {
    if (!names[n]) continue
    for (i = 0; i < windows.length; i++) {
      var cls = String(windows[i].wmClass || "").toLowerCase()
      if (cls.indexOf(names[n]) >= 0 && (!best || windows[i].focusOrder < best.focusOrder)) best = windows[i]
    }
  }
  if (best) return { kind: "focus", address: best.address }
  var host = hostOf(row.source)
  if (host) return { kind: "url", url: "https://" + host + "/" }
  var link = text(row.link)
  if (/^https?:\/\/[^\s]+$/i.test(link) && link.length <= 4096) return { kind: "url", url: link }
  if (text(row.app)) return { kind: "app", app: text(row.app) }
  return { kind: "none" }
}
