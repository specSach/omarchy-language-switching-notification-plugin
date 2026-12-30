const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const model = require("../LayoutModel.js")

const keyboard = (name, index, layout = "us,ru") => ({ name, layout, active_layout_index: index })

test("the virtual main keyboard and hardware buttons cannot steal the selection", () => {
  const laptop = keyboard("laptop", 1)
  const usb = keyboard("wireless-keyboard", 0)
  const devices = model.keyboards([
    { ...keyboard("hl-virtual-keyboard-fcitx5", 1), main: true },
    keyboard("power-button-1", 0), laptop, keyboard("intel-hid-events", 0), usb
  ])
  assert.deepEqual(devices, [laptop, usb])
  assert.equal(model.choose(devices, usb.name), usb)
  assert.equal(model.choose(devices, "disconnected"), laptop)
})

test("identify the actual change when two keyboards have different starting groups", () => {
  const before = [keyboard("usb", 0), keyboard("laptop", 1)]
  const after = [keyboard("laptop", 0), keyboard("usb", 0)]
  const events = ["laptop", "usb", "hl-virtual-keyboard-fcitx5"]
  assert.equal(model.change(before, after, events), after[0])
  assert.equal(model.change(after, after, events), null)
  assert.equal(model.change([], after, events), null)
  assert.equal(model.change(before, [keyboard("usb", 1, "de,it")], events), null)
})

test("variants, shared language codes and an unavailable XKB table", () => {
  const briefs = model.briefs(`- layout: 'us'
  variant: ''
  brief: 'en'
- layout: 'gb'
  variant: ''
  brief: 'en'
- layout: 'us'
  variant: 'intl'
  brief: 'en'
- layout: 'de'
  variant: 'ru'
  brief: 'ru'`)
  assert.deepEqual(model.labels({ layout: "us,gb" }, briefs), ["US", "GB"])
  assert.deepEqual(model.labels({ layout: "us,us", variant: ",intl" }, briefs), ["US1", "US2"])
  assert.deepEqual(model.labels({ layout: "us,de", variant: ",ru" }, briefs), ["EN", "RU"])
  assert.deepEqual(model.labels({ layout: "us,ru" }, {}), ["EN", "RU"])
})

test("Fcitx uses XKB for the primary keyboard and its own label for engines", () => {
  const methods = ["keyboard-us", "keyboard-de", "mozc"]
  assert.equal(model.inputLabel({ methods, current: methods[0] }, {}), "")
  assert.equal(model.inputLabel({ methods, current: methods[1] }, {}), "DE")
  assert.equal(model.inputLabel({ methods, current: "mozc", label: "あ" }, {}), "あ")
})

test("bad configuration falls back safely; layout labels cannot inject markup", () => {
  assert.deepEqual(model.settings("{"), model.settings("{}"))
  assert.equal(model.settings('{"displayDuration":-100}').displayDuration, 250)
  assert.equal(model.settings('{"position":"center"}').position, "bottom-right")
  assert.deepEqual(model.labels({ layout: "<img src=x>" }, {}), ["IMG"])
})

test("the plugin ships one nonempty caption per Omarchy locale", () => {
  const directory = path.resolve(__dirname, "../i18n")
  const files = fs.readdirSync(directory).filter(name => name.endsWith(".json"))
  const registry = "/usr/share/omarchy/default/i18n/locales.json"
  const expected = fs.existsSync(registry) ? Object.keys(JSON.parse(fs.readFileSync(registry))) : ["en", "ru"]
  for (const locale of expected) assert.ok(files.includes(`${locale}.json`), locale)
  for (const name of files) {
    const data = JSON.parse(fs.readFileSync(path.join(directory, name)))
    assert.ok(typeof data.layout === "string" && data.layout.trim(), name)
  }
})
