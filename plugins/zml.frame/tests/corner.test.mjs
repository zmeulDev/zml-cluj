import test from "node:test"
import assert from "node:assert/strict"
import { loadLib } from "./loadLib.mjs"

const Corner = loadLib("Corner.js")
const round = (p) => ({ x: Math.round(p.x * 1e9) / 1e9, y: Math.round(p.y * 1e9) / 1e9 })

test("starts at the screen corner and ends on both edges", () => {
  const pts = Corner.cornerPoints(15, 32, 5)
  assert.deepEqual(round(pts[0]), { x: 0, y: 0 })
  assert.deepEqual(round(pts[1]), { x: 15, y: 0 })
  assert.deepEqual(round(pts[pts.length - 1]), { x: 0, y: 15 })
})

test("has segments + 2 points", () => {
  assert.equal(Corner.cornerPoints(15, 32, 5).length, 34)
})

test("curve stays inside the corner square and bulges past a circle", () => {
  const pts = Corner.cornerPoints(15, 32, 5)
  for (const p of pts) {
    assert.ok(p.x >= 0 && p.x <= 15, `x ${p.x}`)
    assert.ok(p.y >= 0 && p.y <= 15, `y ${p.y}`)
  }
  const mid = pts[17]
  const circle = 15 - 15 * Math.SQRT1_2
  assert.ok(Math.hypot(mid.x, mid.y) < Math.hypot(circle, circle))
})

test("x is monotonic along the curve", () => {
  const pts = Corner.cornerPoints(15, 32, 5)
  for (let i = 2; i < pts.length; i++) assert.ok(pts[i].x <= pts[i - 1].x + 1e-12)
})

test("mirrorX flips around the width", () => {
  assert.deepEqual(Corner.mirrorX([{ x: 0, y: 0 }, { x: 15, y: 3 }], 100), [{ x: 100, y: 0 }, { x: 85, y: 3 }])
})

test("bad input gives no shape", () => {
  assert.deepEqual(Corner.cornerPoints(0, 32, 5), [])
  assert.deepEqual(Corner.cornerPoints(NaN, 32, 5), [])
})

test("defaults match a MacBook-like corner", () => {
  assert.equal(Corner.EXTENT, 15)
  assert.equal(Corner.SEGMENTS, 32)
  assert.equal(Corner.EXPONENT, 5)
})

const screen = { x: 0, y: 0, width: 3440, height: 1440 }
const win = (fullscreen, ws, at = [0, 0], size = [3440, 1440]) =>
  ({ workspace: { id: ws.id, name: ws.name }, lastIpcObject: { fullscreen, at, size } })
const ws1 = { id: 1, name: "1" }

test("a real fullscreen window covering the screen hides the corners", () => {
  assert.equal(Corner.coveredByFullscreen([win(2, ws1)], 1, true, null, screen), true)
})

test("a maximized window does not hide the corners", () => {
  assert.equal(Corner.coveredByFullscreen([win(1, ws1, [0, 28], [3440, 1412])], 1, true, null, screen), false)
})

test("fullscreen on another workspace does not hide the corners", () => {
  assert.equal(Corner.coveredByFullscreen([win(2, { id: 2, name: "2" })], 1, true, null, screen), false)
})

test("a fullscreen window scrolled off the screen does not hide the corners", () => {
  assert.equal(Corner.coveredByFullscreen([win(2, ws1, [3440, 0])], 1, true, null, screen), false)
})

test("a fullscreen window on the open special workspace hides the corners", () => {
  const scratch = { id: -98, name: "special:scratchpad" }
  assert.equal(Corner.coveredByFullscreen([win(2, scratch)], 1, false, "special:scratchpad", screen), true)
})

test("no window info means the corners stay", () => {
  assert.equal(Corner.coveredByFullscreen([{ workspace: ws1, lastIpcObject: null }], 1, true, null, screen), false)
  assert.equal(Corner.coveredByFullscreen(null, 1, true, null, screen), false)
})
