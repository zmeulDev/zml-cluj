import test from "node:test"
import assert from "node:assert/strict"
import { loadLib } from "./loadLib.mjs"

const Memory = loadLib("Memory.js")
const saved1 = { tiled: false, at: [100, 200], size: [800, 600] }
const saved2 = { tiled: false, at: [1, 2], size: [3, 4] }
const placed1 = { x: 10, y: 38, width: 1705, height: 1332 }
const placed2 = { x: 1725, y: 38, width: 1705, height: 1332 }

test("remember keeps the first saved state and the latest placed rect", () => {
  let mem = Memory.remember(Memory.empty(), "0xa", saved1, placed1)
  mem = Memory.remember(mem, "0xa", saved2, placed2, { size: [1705, 1332] })
  const entry = Memory.lookup(mem, "0xa", { size: [1705, 1332] })
  assert.deepEqual(entry.saved, saved1)
  assert.deepEqual(entry.placed, placed2)
})

test("remember does not change the memory it is given", () => {
  const mem = Memory.empty()
  Memory.remember(mem, "0xa", saved1, placed1)
  assert.deepEqual(mem, {})
})

test("lookup tolerates a pixel or two of difference", () => {
  const mem = Memory.remember(Memory.empty(), "0xa", saved1, placed1)
  assert.notEqual(Memory.lookup(mem, "0xa", { size: [1706, 1332] }), null)
})

test("lookup forgets a window resized by hand", () => {
  const mem = Memory.remember(Memory.empty(), "0xa", saved1, placed1)
  assert.equal(Memory.lookup(mem, "0xa", { size: [1745, 1332] }), null)
})

test("forget removes the entry", () => {
  const mem = Memory.forget(Memory.remember(Memory.empty(), "0xa", saved1, placed1), "0xa")
  assert.equal(Memory.lookup(mem, "0xa", { size: [1705, 1332] }), null)
})

test("lookup of a window never tiled is null", () => {
  assert.equal(Memory.lookup(Memory.empty(), "0xb", { size: [800, 600] }), null)
})

test("tiling again after a hand resize saves the new size, not the old one", () => {
  let mem = Memory.remember(Memory.empty(), "0xa", saved1, placed1, { size: [800, 600] })
  const resized = { tiled: false, at: [10, 68], size: [1200, 900] }
  mem = Memory.remember(mem, "0xa", resized, placed2, { size: [1200, 900] })
  assert.deepEqual(Memory.lookup(mem, "0xa", { size: [1705, 1332] }).saved, resized)
})

test("a window that could not shrink to its zone (a minimum size) still counts as tiled", () => {
  let mem = Memory.remember(Memory.empty(), "0xa", saved1, placed1, { size: [800, 600] })
  mem = Memory.settle(mem, "0xa", [1800, 1332])
  assert.notEqual(Memory.lookup(mem, "0xa", { size: [1800, 1332] }), null)
  assert.equal(Memory.lookup(mem, "0xa", { size: [1705, 1332] }), null)
})

test("settle ignores a window it does not remember", () => {
  assert.deepEqual(Memory.settle(Memory.empty(), "0xb", [1, 2]), {})
})
