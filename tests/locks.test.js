const test = require("node:test")
const assert = require("node:assert/strict")
const locks = require("../Locks.js")
const model = require("../LayoutModel.js")
const config = require("../Config.js")

const defaults = config.resolve({}, "")
const keyboard = (capsLock, numLock, name = "laptop") =>
  ({ name, address: name, layout: "us,ru", capsLock, numLock })
const events = (...keys) => keys.reduce((queue, key) =>
  locks.enqueue(queue, locks.event("osd.language_nt:" + key)), [])

test("either key can turn on or off with the other key in either state", () => {
  for (const caps of [false, true]) for (const num of [false, true]) {
    const before = keyboard(caps, num)
    for (const kind of ["caps", "num"]) {
      const after = {...before, [kind + "Lock"]: !before[kind + "Lock"]}
      const result = locks.reconcile([before], [after], events(kind, kind + ":up"))
      assert.deepEqual(result, {changes: [{kind, device: after}], pending: []})
      assert.equal(locks.reconcile([after], [after], events(kind + ":up")).changes.length, 0)
    }
  }
})

test("delayed unlock survives a hold, bounded retries and a late release", () => {
  for (const key of ["caps", "num"]) {
    const on = keyboard(true, true)
    const off = {...on, [key + "Lock"]: false}
    let queue = events(key)
    for (let i = 0; i < 5; i++) {
      const result = locks.reconcile([on], [on], queue)
      assert.equal(result.changes.length, 0)
      queue = result.pending
    }
    assert.deepEqual(queue, [])
    const up = locks.event(`osd.language_nt:${key}:up`)
    const late = locks.reconcile([on], [on], locks.enqueue(queue, up))
    assert.deepEqual(locks.reconcile([on], [off], late.pending).changes, [{kind:key, device:off}])
  }
})

test("Num Lock on the laptop is reported even when the wireless keyboard was already on", () => {
  const laptop = keyboard(false, false)
  const usb = keyboard(true, true, "usb")
  const changed = keyboard(false, true)
  const after = model.keyboards([changed, {...usb, capsLock:false}, keyboard(true,true,"hl-virtual-keyboard-fcitx5")])
  const result = locks.reconcile([usb, laptop], after, events("num"))
  assert.deepEqual(result.changes, [{kind:"num", device:changed}])
  assert.equal(locks.presentation(result.changes, {...defaults,numLock:false}, null), null)
})

test("hotplug, unrelated changes and contradictory snapshots never fabricate a transition", () => {
  const before = keyboard(false, false)
  const other = keyboard(true, false, "usb")
  for (const after of [[], [other], [keyboard(false,true)], [{...keyboard(true,true), address:"new"}],
    [keyboard(true,true), keyboard(false,true,"usb")]]) {
    assert.deepEqual(locks.reconcile([before, other], after, events("caps")).changes, [])
  }
  for (const event of ["caps", "osd.language_nt:caps:up:up", "osd.language_nt:numLock", "osd.language_nt:other"])
    assert.equal(locks.event(event), null)
})

test("chords preserve press order, individual toggles and the most recent confirmed state", () => {
  const before = keyboard(true, false)
  const device = keyboard(false, true)
  for (const [first, last] of [["caps", "num"], ["num", "caps"]]) {
    const queue = events(first, last, last + ":up", first + ":up")
    const {changes} = locks.reconcile([before], [device], queue)
    assert.deepEqual(locks.presentation(changes, defaults, null), {kind:last, both:true, device})
    assert.deepEqual(locks.presentation(changes, {...defaults, combineLocks:false}, null), {kind:last, both:false, device})
    assert.deepEqual(locks.presentation(changes, {...defaults, [last+"Lock"]:false}, null), {kind:first, both:false, device})
    assert.equal(locks.presentation(changes, {...defaults,capsLock:false,numLock:false}, null), null)
  }
})

test("successive cards combine only on the same keyboard and use one coherent snapshot", () => {
  const first = {kind:"num", device:keyboard(false,true), both:false}
  const device = keyboard(true,true)
  const both = locks.presentation([{kind:"caps",device}], defaults, first)
  assert.deepEqual(both, {kind:"caps", device, both:true})
  const off = keyboard(false,true)
  assert.deepEqual(locks.presentation([{kind:"caps",device:off}], defaults, both), {kind:"caps",device:off,both:true})
  assert.equal(locks.presentation([{kind:"caps",device:keyboard(true,false,"usb")}], defaults, first).both, false)
})

test("lock timing is independent of layout timing and bad settings are rejected", () => {
  const raw = config.validate({lockDuration:1200, displayDuration:300, layoutLocks:true, lockColors:false})
  assert.deepEqual(raw.errors, [])
  assert.equal(config.resolve(raw.values, "").lockDuration, 1200)
  assert.deepEqual(config.validate({lockDuration:0, combineLocks:"yes"}).errors, ["lockDuration","combineLocks"])
})
