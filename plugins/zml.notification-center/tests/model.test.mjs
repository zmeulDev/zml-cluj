import test from "node:test"
import assert from "node:assert/strict"
import { loadLib } from "./loadLib.mjs"

const M = loadLib("Model.js")
const row = (key, extra = {}) => ({ key, app: "WhatsApp", summary: "Ana", body: "Hi", groupKey: "app:whatsapp", ts: 100, closed_reason: "expired", ...extra })
const empty = () => ({ kept: [], cleared: {} })

test("parseRows rejects junk", () => {
  for (const text of ["{", "{}", "null", "x".repeat(2000001)]) assert.deepEqual(M.parseRows(text), [])
  assert.deepEqual(M.parseRows(JSON.stringify([row("bad key!"), row("ok")])).map((r) => r.key), ["ok"])
  assert.deepEqual(M.parseRows(JSON.stringify([row("nots", { ts: "x" })])), [])
})

test("merge keeps rows Omarchy has dropped", () => {
  const s = M.merge({ kept: [row("a1")], cleared: {} }, [], [])
  assert.deepEqual(s.kept.map((r) => r.key), ["a1"])
})

test("merge prefers live over history over kept", () => {
  const s = M.merge({ kept: [row("a1", { summary: "kept" })], cleared: {} },
    [row("a1", { summary: "live" })], [row("a1", { summary: "history" })])
  assert.equal(s.kept.length, 1)
  assert.equal(s.kept[0].summary, "live")
  const t = M.merge({ kept: [row("a1", { summary: "kept" })], cleared: {} }, [], [row("a1", { summary: "history" })])
  assert.equal(t.kept[0].summary, "history")
})

test("merge caps at 100 newest", () => {
  const history = Array.from({ length: 120 }, (_, i) => row("k" + (i + 1), { ts: i + 1 }))
  const s = M.merge(empty(), [], history)
  assert.equal(M.KEEP_LIMIT, 100)
  assert.equal(s.kept.length, 100)
  assert.equal(s.kept[0].ts, 120)
  assert.equal(s.kept[99].ts, 21)
})

test("cleared rows never come back while Omarchy still has them", () => {
  let s = M.merge(empty(), [], [row("a1"), row("a2", { ts: 90 })])
  s = M.clear(s, ["a1"], 500)
  assert.deepEqual(s.kept.map((r) => r.key), ["a2"])
  s = M.merge(s, [], [row("a1"), row("a2", { ts: 90 })])
  assert.deepEqual(s.kept.map((r) => r.key), ["a2"])
  assert.equal(s.cleared.a1, 500)
})

test("cleared keys are forgotten once Omarchy forgets them", () => {
  const s = M.merge({ kept: [], cleared: { a1: 500 } }, [], [], 500 + 3 * 86400)
  assert.equal("a1" in s.cleared, false)
})

test("a fresh clear survives a merge that sees no Omarchy rows yet", () => {
  // The state file can load before history.json, or history.json can be
  // briefly unreadable: a recent clear must not be lost to that.
  let s = M.merge({ kept: [], cleared: { a1: 1000 } }, [], [], 1000 + 60)
  assert.equal(s.cleared.a1, 1000)
  s = M.merge(s, [], [row("a1", { ts: 900 })], 1000 + 120)
  assert.deepEqual(s.kept, [])
})

test("an updated notification under a cleared key shows again", () => {
  const s = M.merge({ kept: [], cleared: { a1: 500 } }, [], [row("a1", { ts: 600 })], 700)
  assert.deepEqual(s.kept.map((r) => r.key), ["a1"])
  assert.equal("a1" in s.cleared, false)
})

test("parseState survives a corrupt file", () => {
  assert.deepEqual(M.parseState("garbage"), { kept: [], cleared: {} })
  assert.deepEqual(M.parseState(JSON.stringify({ version: 1, kept: "x", cleared: [1] })), { kept: [], cleared: {} })
  const ok = M.parseState(JSON.stringify({ version: 1, kept: [row("a1")], cleared: { a2: 5, "bad key": 1, a3: "x" } }))
  assert.deepEqual(ok.kept.map((r) => r.key), ["a1"])
  assert.deepEqual(ok.cleared, { a2: 5 })
})

test("visible leaves out toasts, empty rows, clicked and closed banners", () => {
  const rows = [
    row("t", { groupKey: "toast:t" }),
    row("e", { summary: "", body: "" }),
    row("act", { closed_reason: "activated" }),
    row("dis", { closed_reason: "dismissed" }),
    row("exp"),
    row("live", { closed_reason: undefined }),
  ]
  assert.deepEqual(M.visible(rows).map((r) => r.key), ["exp", "live"])
})

test("groups by app, case-insensitive, newest group first", () => {
  const g = M.groups([
    row("w1", { ts: 100 }), row("p1", { app: "Proton Mail", ts: 250 }),
    row("w3", { ts: 300 }), row("w2", { app: "whatsapp", ts: 200 }),
  ])
  assert.deepEqual(g.map((x) => x.id), ["app:whatsapp", "app:proton mail"])
  assert.deepEqual(g[0].rows.map((r) => r.ts), [300, 200, 100])
  assert.equal(g[1].app, "Proton Mail")
})

test("a row with no app gets its own group", () => {
  const g = M.groups([row("x1", { app: "" }), row("x2", { app: "", ts: 50 })])
  assert.deepEqual(g.map((x) => x.id), ["key:x1", "key:x2"])
})

const nowDate = new Date(2026, 11, 21, 20, 44, 0)
const now = nowDate.getTime() / 1000
const at = (y, mo, d, h, mi) => new Date(y, mo, d, h, mi).getTime() / 1000

test("relativeTime reads like macOS", () => {
  assert.deepEqual(M.relativeTime(now - 30, now, nowDate), { kind: "now", value: 0 })
  assert.deepEqual(M.relativeTime(now - 5 * 60, now, nowDate), { kind: "minutes", value: 5 })
  assert.deepEqual(M.relativeTime(now - 2 * 3600, now, nowDate), { kind: "hours", value: 2 })
  assert.equal(M.relativeTime(at(2026, 11, 20, 23, 0), now, nowDate).kind, "yesterday")
  assert.deepEqual(M.relativeTime(at(2026, 11, 18, 10, 0), now, nowDate), { kind: "weekday", value: 5 })
  const old = at(2026, 11, 11, 10, 0)
  assert.deepEqual(M.relativeTime(old, now, nowDate), { kind: "date", value: old })
  assert.equal(M.relativeTime(now + 30, now, nowDate).kind, "now")
})

test("parseExecArgv accepts a clean argv only", () => {
  assert.deepEqual(M.parseExecArgv('["omarchy-update"]'), ["omarchy-update"])
  assert.deepEqual(M.parseExecArgv(["a", "b"]), ["a", "b"])
  for (const bad of ['["-rf"]', "[]", '"ls"', "[1]", '["a\\u0000b"]', JSON.stringify(Array(33).fill("x")), "", "nope", '[""]'])
    assert.equal(M.parseExecArgv(bad), null, bad)
})

test("screenshotImage finds the png", () => {
  const actions = JSON.stringify([{ label: "Open", argv: ["xdg-open", "/home/u/Pictures/shot.png"] }])
  assert.equal(M.screenshotImage({ app: "omasnap", execActions: actions }), "/home/u/Pictures/shot.png")
  assert.equal(M.screenshotImage({ app: "other", execActions: actions }), "")
  assert.equal(M.screenshotImage({ app: "omasnap", execActions: JSON.stringify([{ argv: ["xdg-open", "rel.png"] }]) }), "")
})

test("hostOf takes hostnames only", () => {
  assert.equal(M.hostOf("Web.WhatsApp.com"), "web.whatsapp.com")
  assert.equal(M.hostOf("Slack"), "")
  assert.equal(M.hostOf("a b.com"), "")
})

const windows = [
  { address: "0xaaa", pid: 42, wmClass: "kitty", focusOrder: 3 },
  { address: "0xbbb", pid: 7, wmClass: "WhatsApp", focusOrder: 5 },
  { address: "0xccc", pid: 8, wmClass: "whatsapp", focusOrder: 1 },
]

test("clickAction follows Omarchy's order", () => {
  assert.deepEqual(M.clickAction({ app: "WhatsApp", execArgv: '["omarchy-update"]' }, windows), { kind: "exec", argv: ["omarchy-update"] })
  const shot = JSON.stringify([{ argv: ["xdg-open", "/tmp/s.png"] }])
  assert.deepEqual(M.clickAction({ app: "omasnap", execActions: shot }, windows), { kind: "open", path: "/tmp/s.png" })
  assert.deepEqual(M.clickAction({ app: "Herdr", senderPid: 42 }, windows), { kind: "focus", address: "0xaaa" })
  assert.deepEqual(M.clickAction({ app: "WhatsApp", source: "WhatsApp" }, windows), { kind: "focus", address: "0xccc" })
  assert.deepEqual(M.clickAction({ app: "Chrome", source: "web.whatsapp.com" }, []), { kind: "url", url: "https://web.whatsapp.com/" })
  assert.deepEqual(M.clickAction({ app: "X", link: "https://example.com/a" }, []), { kind: "url", url: "https://example.com/a" })
  assert.deepEqual(M.clickAction({ app: "Herdr" }, []), { kind: "app", app: "Herdr" })
  assert.deepEqual(M.clickAction({}, windows), { kind: "none" })
})

test("clickAction never opens a javascript: link", () => {
  assert.deepEqual(M.clickAction({ link: "javascript:alert(1)" }, []), { kind: "none" })
})
