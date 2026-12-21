import test from "node:test"
import assert from "node:assert/strict"
import { loadLib } from "./loadLib.mjs"

const Zones = loadLib("Zones.js")
const mon = { x: 0, y: 0, width: 3440, height: 1440, scale: 1, transform: 0, reserved: [0, 28, 0, 0] }
const area = Zones.usableArea(mon, 60, 10)
const gap = 10

test("usableArea removes the bar, the dock and the outer gaps", () => {
  assert.deepEqual(area, { x: 10, y: 38, width: 3420, height: 1332 })
})

test("usableArea works on a second, scaled and rotated monitor", () => {
  const second = { x: 3440, y: 0, width: 3840, height: 2160, scale: 1.5, transform: 1, reserved: [0, 28, 0, 0] }
  assert.deepEqual(Zones.usableArea(second, 60, 10), { x: 3450, y: 38, width: 1420, height: 2452 })
})

test("halves split with the gap between them", () => {
  assert.deepEqual(Zones.zoneRect("left", area, gap), { x: 10, y: 38, width: 1705, height: 1332 })
  assert.deepEqual(Zones.zoneRect("right", area, gap), { x: 1725, y: 38, width: 1705, height: 1332 })
  assert.deepEqual(Zones.zoneRect("top", area, gap), { x: 10, y: 38, width: 3420, height: 661 })
  assert.deepEqual(Zones.zoneRect("bottom", area, gap), { x: 10, y: 709, width: 3420, height: 661 })
})

test("quarters combine both splits", () => {
  assert.deepEqual(Zones.zoneRect("top-left", area, gap), { x: 10, y: 38, width: 1705, height: 661 })
  assert.deepEqual(Zones.zoneRect("bottom-right", area, gap), { x: 1725, y: 709, width: 1705, height: 661 })
})

test("fill is the usable area and center keeps the window's size", () => {
  assert.deepEqual(Zones.zoneRect("fill", area, gap), area)
  assert.deepEqual(Zones.zoneRect("center", area, gap, { width: 1099, height: 1121 }), { x: 1170, y: 143, width: 1099, height: 1121 })
})

test("center caps a window larger than the usable area", () => {
  assert.deepEqual(Zones.zoneRect("center", area, gap, { width: 5000, height: 2000 }), area)
})

test("unknown zone gives null", () => {
  assert.equal(Zones.zoneRect("nope", area, gap), null)
})

test("classifyPointer maps edges and corners to zones", () => {
  const c = (x, y) => Zones.classifyPointer(x, y, 3440, 1440)
  assert.equal(c(0, 500), "left")
  assert.equal(c(3439, 500), "right")
  assert.equal(c(1700, 0), "fill")
  assert.equal(c(0, 50), "top-left")
  assert.equal(c(50, 0), "top-left")
  assert.equal(c(3439, 1430), "bottom-right")
  assert.equal(c(1700, 1439), "")
  assert.equal(c(500, 500), "")
})

test("arrangeZones lists the zones of each arrangement", () => {
  assert.deepEqual(Zones.arrangeZones("quarters"), ["top-left", "top-right", "bottom-left", "bottom-right"])
  assert.deepEqual(Zones.arrangeZones("left-right"), ["left", "right"])
  assert.deepEqual(Zones.arrangeZones("right-left"), ["right", "left"])
  assert.deepEqual(Zones.arrangeZones("top-bottom"), ["top", "bottom"])
  assert.deepEqual(Zones.arrangeZones("x"), [])
})

const client = (address, ws, focusHistoryID, extra) =>
  Object.assign({ address, workspace: { id: ws, name: String(ws) }, monitor: 0, focusHistoryID, mapped: true, hidden: false, tags: [] }, extra || {})
const clients = [
  client("0xb", 1, 2), client("0xa", 1, 0), client("0xc", 1, 1), client("0xd", 2, 3),
  client("0xf", 1, 5, { hidden: true })
]

test("arrangeTargets takes the active window then recent ones on its workspace", () => {
  assert.deepEqual(Zones.arrangeTargets(clients, "0xa", 4), ["0xa", "0xc", "0xb"])
  assert.deepEqual(Zones.arrangeTargets(clients, "0xa", 2), ["0xa", "0xc"])
})

test("arrangeTargets includes a window brought back from the dock (Omarchy leaves its minimized tag)", () => {
  const back = clients.concat([client("0xe", 1, 4, { tags: ["omarchy-minimized-from-1"] })])
  assert.deepEqual(Zones.arrangeTargets(back, "0xa", 4), ["0xa", "0xc", "0xb", "0xe"])
})

test("arrangeTargets does nothing for an active window that was minimized", () => {
  const gone = [client("0xa", -99, 0, { workspace: { id: -99, name: "special:minimized" } }), client("0xb", -99, 1)]
  assert.deepEqual(Zones.arrangeTargets(gone, "0xa", 2), [])
})

test("isUsable: mapped, shown and on a normal workspace", () => {
  assert.equal(Zones.isUsable(client("0xa", 1, 0)), true)
  assert.equal(Zones.isUsable(client("0xa", 1, 0, { tags: ["omarchy-minimized-from-1"] })), true)
  assert.equal(Zones.isUsable(client("0xa", -99, 0, { workspace: { id: -99, name: "special:minimized" } })), false)
  assert.equal(Zones.isUsable(client("0xa", 1, 0, { hidden: true })), false)
  assert.equal(Zones.isUsable(client("0xa", 1, 0, { mapped: false })), false)
  assert.equal(Zones.isUsable(null), false)
})

test("arrangeTargets is empty when the active window is gone", () => {
  assert.deepEqual(Zones.arrangeTargets(clients, "0xz", 2), [])
})

test("hasTitlebar: Omarchy's titlebar tag, except browsers that draw their own frame and pip windows", () => {
  assert.equal(Zones.hasTitlebar({ class: "foot", tags: ["omarchy-titlebar*"] }), true)
  assert.equal(Zones.hasTitlebar({ class: "chrome-web.whatsapp.com__-Default", tags: ["omarchy-titlebar*"] }), true)
  assert.equal(Zones.hasTitlebar({ class: "google-chrome", tags: ["omarchy-titlebar*"] }), false)
  assert.equal(Zones.hasTitlebar({ class: "brave-browser", tags: ["omarchy-titlebar"] }), false)
  assert.equal(Zones.hasTitlebar({ class: "mpv", tags: ["omarchy-titlebar*", "pip*"] }), false)
  assert.equal(Zones.hasTitlebar({ class: "foot", tags: [] }), false)
})

test("windowRect leaves room above the window for its titlebar", () => {
  assert.deepEqual(Zones.windowRect({ x: 10, y: 38, width: 1705, height: 1332 }, 30), { x: 10, y: 68, width: 1705, height: 1302 })
  assert.deepEqual(Zones.windowRect({ x: 10, y: 38, width: 1705, height: 1332 }, 0), { x: 10, y: 38, width: 1705, height: 1332 })
})

test("hasTitlebar: the webcam overlay and Hermes HUD never get one", () => {
  assert.equal(Zones.hasTitlebar({ class: "WebcamOverlay-small", tags: ["omarchy-titlebar*"] }), false)
  assert.equal(Zones.hasTitlebar({ class: "Hermes", title: "Hermes HUD", tags: ["omarchy-titlebar*"] }), false)
  assert.equal(Zones.hasTitlebar({ class: "Hermes", title: "Hermes", tags: ["omarchy-titlebar*"] }), true)
})

test("clampRect keeps a restored window on screen", () => {
  const a = { x: 10, y: 38, width: 3420, height: 1332 }
  assert.deepEqual(Zones.clampRect({ x: 3000, y: 1200, width: 1100, height: 760 }, a), { x: 2330, y: 610, width: 1100, height: 760 })
  assert.deepEqual(Zones.clampRect({ x: -500, y: 0, width: 1100, height: 760 }, a), { x: 10, y: 38, width: 1100, height: 760 })
  assert.deepEqual(Zones.clampRect({ x: 100, y: 100, width: 5000, height: 760 }, a), { x: 10, y: 100, width: 5000, height: 760 })
})

test("hasTitlebar: a Chromium browser set to use the system title bar gets Omarchy's", () => {
  const chrome = { class: "google-chrome", tags: ["omarchy-titlebar*"] }
  assert.equal(Zones.hasTitlebar(chrome, ["google-chrome"]), true)
  assert.equal(Zones.hasTitlebar(chrome, ["brave-browser"]), false)
  assert.equal(Zones.hasTitlebar(chrome), false)
  assert.equal(Zones.hasTitlebar({ class: "google-chrome", tags: [] }, ["google-chrome"]), false)
})
