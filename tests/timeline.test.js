const test = require("node:test")
const assert = require("node:assert/strict")
const timeline = require("../Timeline.js")
const config = require("../Config.js")
const defaults = config.resolve({}, "")

test("the panel defaults to Russian independently of system or saved 1.4.0 indicator preferences", () => {
  assert.equal(defaults.uiLanguage, "system")
  assert.equal(defaults.settingsLanguage, "ru")
  for (const uiLanguage of ["ru", "en", "system"]) {
    assert.equal(config.resolve({uiLanguage}, "").settingsLanguage, "ru")
    for (const settingsLanguage of ["ru", "en"]) {
      const saved = config.validate({uiLanguage, settingsLanguage})
      assert.deepEqual(saved.errors, [])
      const active = config.resolve(saved.values, "DP-1")
      assert.equal(active.uiLanguage, uiLanguage)
      assert.equal(active.settingsLanguage, settingsLanguage)
    }
  }
  assert.deepEqual(config.validate({uiLanguage:"../other"}).errors, ["uiLanguage"])
  assert.deepEqual(config.validate({settingsLanguage:"system"}).errors, ["settingsLanguage"])
  assert.deepEqual(config.validate({screens:{HDMI:{settingsLanguage:"en"}}}).errors, ["settingsLanguage"])
})

test("layout and both keys survive every order and expire independently", () => {
  for (const first of ["caps","num"]) {
    const second = first === "caps" ? "num" : "caps"
    for (const order of [[first,second,"layout"],[first,"layout",second],["layout",first,second]]) {
      let rows = []
      order.forEach((kind, i) => {
        rows = timeline.update(rows, [kind], 100 * i, kind === "layout" ? 900 : 1200, defaults)
      })
      assert.deepEqual(rows.map(row => row.kind), order)
      assert.deepEqual(timeline.live(rows, 1150).map(row => row.kind), [first, second])
      assert.deepEqual(timeline.live(rows, 1350).map(row => row.kind), order[2] === "layout" ? [] : [second])
      assert.deepEqual(timeline.live(rows, 1400), [])
    }
  }
})

test("rapid reversals neither duplicate rows nor extend unrelated deadlines", () => {
  let rows = timeline.update([], ["caps","num"], 0, 1200, defaults)
  for (let i = 0; i < 80; ++i) {
    rows = timeline.update(rows, [i % 2 ? "caps" : "layout"], 10 * i, 900, defaults)
    assert.equal(rows.length, 3)
  }
  assert.deepEqual(timeline.live(rows, 1200), [{kind:"layout",until:1680},{kind:"caps",until:1690}])
  assert.deepEqual(timeline.update(rows, ["num"], 1700, 1200, defaults), [{kind:"num",until:2900}])
})

test("combining lock keys is independent from combining keys and layouts", () => {
  const layout = timeline.update([], ["layout"], 0, 900, defaults)
  const onlyKeys = {...defaults, combineLayout:false}
  const keys = timeline.update(layout, ["num","caps"], 150, 1200, onlyKeys)
  assert.deepEqual(keys.map(row => row.kind), ["num","caps"])
  assert.deepEqual(timeline.update(keys, ["layout"], 180, 900, onlyKeys), [{kind:"layout",until:1080}])
  assert.deepEqual(timeline.update(layout, ["num","caps"], 150, 1200,
    {...defaults,combineLocks:false}).map(row => row.kind), ["layout","caps"])
})
