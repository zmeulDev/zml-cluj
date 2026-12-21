import test from "node:test"
import assert from "node:assert/strict"
import { loadLib } from "./loadLib.mjs"

const Bridge = loadLib("Bridge.js")
const rect = { x: 10, y: 38, width: 1705, height: 1332 }

function inOrder(text, parts) {
  let at = -1
  for (const part of parts) {
    const next = text.indexOf(part, at + 1)
    assert.ok(next > at, `expected "${part}" after position ${at} in:\n${text}`)
    at = next
  }
}

test("normalizeAddress accepts bare hex and lowercases it", () => {
  assert.equal(Bridge.normalizeAddress("5633B372AE00"), "0x5633b372ae00")
  assert.equal(Bridge.normalizeAddress("0xABC"), "0xabc")
})

test("normalizeAddress refuses anything that is not an address", () => {
  assert.equal(Bridge.normalizeAddress("0x1; os.execute('x')"), "")
  assert.equal(Bridge.normalizeAddress(""), "")
  assert.equal(Bridge.normalizeAddress(null), "")
})

test("buildPlaceLua refuses an invalid address", () => {
  assert.equal(Bridge.buildPlaceLua("0x1; x", rect), "")
})

test("buildPlaceLua clears maximized and fullscreen, floats, then sizes and moves", () => {
  const lua = Bridge.buildPlaceLua("0xabc", rect)
  inOrder(lua, [
    'mode = "maximized", action = "unset"',
    'mode = "fullscreen", action = "unset"',
    'action = "on"',
    "x = 1705, y = 1332, relative = false",
    "x = 10, y = 38, relative = false"
  ])
  for (const call of lua.split("; ")) assert.ok(call.includes('window = "address:0xabc"'), call)
})

test("buildRestoreLua tiles a window that was tiled", () => {
  assert.ok(Bridge.buildRestoreLua("0xabc", { tiled: true }).includes('action = "off"'))
})

test("buildRestoreLua gives back the size where the window was dropped", () => {
  const lua = Bridge.buildRestoreLua("0xabc", { tiled: false, at: [5, 6], size: [800, 600] }, [100, 200])
  inOrder(lua, ["x = 800, y = 600", "x = 100, y = 200"])
})

test("buildRestoreLua without a drop point goes back to the saved place", () => {
  const lua = Bridge.buildRestoreLua("0xabc", { tiled: false, at: [5, 6], size: [800, 600] })
  inOrder(lua, ["x = 800, y = 600", "x = 5, y = 6"])
})

test("buildCloseLua closes that window", () => {
  assert.ok(Bridge.buildCloseLua("0xabc").includes('close({ window = "address:0xabc" })'))
  assert.equal(Bridge.buildCloseLua("bad addr"), "")
})

test("buildSensorLua installs a non-consuming drag sensor that reports zml_snap events", () => {
  const lua = Bridge.buildSensorLua({ edge: 18 })
  assert.ok(lua.includes("zml_snap:"))
  assert.ok(lua.includes("non_consuming = true"))
  assert.ok(lua.includes("__zml_snap_sensor"))
  assert.ok(lua.includes("local EDGE = 18"))
})

test("buildSensorLua keeps the edge band within sane limits", () => {
  assert.ok(Bridge.buildSensorLua({ edge: 9999 }).includes("local EDGE = 64"))
  assert.ok(Bridge.buildSensorLua({}).includes("local EDGE = 18"))
})

test("buildUnsensorLua removes the sensor", () => {
  assert.ok(Bridge.buildUnsensorLua().includes("_G.__zml_snap_sensor = nil"))
})

test("a sensor is removed only by the instance that installed it", () => {
  assert.ok(Bridge.buildSensorLua({ id: "snap_1" }).includes("id = 'snap_1'"))
  assert.ok(Bridge.buildUnsensorLua("snap_1").includes("prev.id == 'snap_1'"))
})

test("sensor ids cannot carry Lua", () => {
  assert.ok(Bridge.buildSensorLua({ id: "x'; os.exit() --" }).includes("id = 'xosexit--'"))
})

test("the release event carries where the window was before the drag", () => {
  assert.ok(Bridge.buildSensorLua({}).includes("emit('release:' .. addr .. ':' .. (dragged and '1' or '0') .. ':' .. sx .. ':' .. sy .. "))
})

test("the sensor stops by itself when nothing moves for 10 seconds (a lost button release)", () => {
  const lua = Bridge.buildSensorLua({})
  assert.ok(lua.includes("local IDLE_TICKS = 300"))
  assert.ok(lua.includes("st.idle >= (st.dragging and IDLE_TICKS or ARM_TICKS)"))
})

test("the sensor follows window.active, because the titlebar and Super+drag swallow the mouse button", () => {
  const lua = Bridge.buildSensorLua({})
  assert.ok(lua.includes("hl.on('window.active', onActive)"))
  assert.ok(lua.includes("if st.held and st.dragging then release() else arm() end"))
})

test("an armed sensor that sees no drag stops after 2 seconds", () => {
  assert.ok(Bridge.buildSensorLua({}).includes("local ARM_TICKS = 60"))
})

test("removing the sensor also drops its window.active subscription", () => {
  assert.ok(Bridge.buildUnsensorLua("").includes("prev.sub:remove()"))
})

test("buildRestoreLua maximizes again a window that was maximized", () => {
  const lua = Bridge.buildRestoreLua("0xabc", { tiled: false, at: [0, 0], size: [3420, 1332], fullscreen: 1 })
  assert.ok(lua.includes('fullscreen({ mode = "maximized", action = "set", window = "address:0xabc" })'))
  const full = Bridge.buildRestoreLua("0xabc", { tiled: false, at: [0, 0], size: [3440, 1440], fullscreen: 2 })
  assert.ok(full.includes('fullscreen({ mode = "fullscreen", action = "set", window = "address:0xabc" })'))
  assert.ok(!Bridge.buildRestoreLua("0xabc", { tiled: false, at: [0, 0], size: [1, 1] }).includes('action = "set"'))
})

test("the release event also carries the size before the drag", () => {
  assert.ok(Bridge.buildSensorLua({}).includes("':' .. sx .. ':' .. sy .. ':' .. sw .. ':' .. sh)"))
})

test("uninstall.sh removes the sensor from Hyprland after the shell restarts", async () => {
  const fs = await import("node:fs")
  const script = fs.readFileSync(new URL("../../../uninstall.sh", import.meta.url), "utf8")
  const restart = script.indexOf("omarchy restart shell")
  const removal = script.indexOf("_G.__zml_snap_sensor = nil")
  assert.ok(restart > 0 && removal > restart, "sensor removal must come after the shell restart")
  assert.ok(script.includes("prev.sub:remove()"))
  assert.ok(script.includes("prev.keys:remove()"))
})

test("Alt is read from the keyboard event, only its two key codes, and nothing else is kept", () => {
  const lua = Bridge.buildSensorLua({})
  assert.ok(lua.includes("st.keys = hl.on('input.keyboard.key', function(code, _, state)"))
  assert.ok(lua.includes("if code == 64 or code == 108 then st.alt = state == 1 end"))
  assert.ok(!lua.includes("'Alt_L'"))
})

test("removing the sensor also drops its keyboard subscription", () => {
  assert.ok(Bridge.buildUnsensorLua("").includes("prev.keys:remove()"))
})
