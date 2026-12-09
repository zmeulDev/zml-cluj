.pragma library

var MINIMIZED_WORKSPACE = "special:minimized"

// Group `hyprctl clients -j` output into apps, most recently used first, the
// way a macOS app switcher lists apps rather than windows. Bounded and
// validated because it is command output.
function appsFromClients(raw) {
  var clients
  try { clients = JSON.parse(raw) } catch (e) { return [] }
  if (!Array.isArray(clients)) return []

  var byClass = {}
  var order = []
  for (var i = 0; i < clients.length && i < 500; i++) {
    var c = clients[i]
    if (!c || typeof c !== "object") continue
    var cls = String(c["class"] || c.initialClass || "").slice(0, 200)
    var address = String(c.address || "")
    if (!cls || !/^0x[0-9a-f]+$/i.test(address)) continue
    var wsName = c.workspace && c.workspace.name ? String(c.workspace.name) : ""
    var minimized = wsName === MINIMIZED_WORKSPACE
    // Scratchpads and other special workspaces aren't apps on the desktop.
    if (!minimized && wsName.indexOf("special:") === 0) continue
    var rank = Number(c.focusHistoryID)
    if (!isFinite(rank) || rank < 0) rank = 9999

    var app = byClass[cls]
    if (!app) {
      app = { appId: cls, title: String(c.title || "").slice(0, 200), address: address, minimized: minimized, rank: rank, windows: 0 }
      byClass[cls] = app
      order.push(app)
    } else if (rank < app.rank) {
      app.rank = rank
      app.address = address
      app.minimized = minimized
      app.title = String(c.title || "").slice(0, 200)
    }
    app.windows++
  }
  order.sort(function(a, b) { return a.rank - b.rank })
  return order
}

function wrap(index, delta, count) {
  if (count <= 0) return 0
  return ((index + delta) % count + count) % count
}

// A terminal app's window carries the app id its launcher gave the terminal
// (--app-id=<id>, or org.omarchy.<command>), so its desktop entry is found
// through the entry's command rather than its name. Mirrors the dock.
function claimingEntry(appId, entries) {
  var id = String(appId || "")
  if (!id) return null
  var flag = "--app-id=" + id
  var command = id.indexOf("org.omarchy.") === 0 ? id.slice("org.omarchy.".length) : ""
  for (var i = 0; i < entries.length; i++) {
    var e = entries[i]
    if (String(e.execString || "").split(/\s+/).indexOf(flag) >= 0) return e
  }
  if (!command) return null
  for (var j = 0; j < entries.length; j++) {
    var program = String((entries[j].command || [])[0] || "")
    if (entries[j].runInTerminal && program.slice(program.lastIndexOf("/") + 1) === command) return entries[j]
  }
  return null
}

// Icon names to try: the entry's icon, then the app id, then for Omarchy
// windows the command name and Omarchy's own icon.
function iconCandidates(entryIcon, appId) {
  var names = []
  var icon = String(entryIcon || "").trim()
  if (icon) names.push(icon)
  var id = String(appId || "").trim()
  if (id) names.push(id)
  if (id.indexOf("org.omarchy.") === 0) {
    var suffix = id.slice("org.omarchy.".length)
    if (suffix) names.push(suffix)
    names.push("omarchy")
  }
  names.push("application-x-executable")
  return names
}
