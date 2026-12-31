const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const model = require("../LayoutModel.js")
const config = require("../Config.js")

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
  assert.equal(config.parse("{"), null)
  assert.equal(config.validate({ displayDuration: -100 }).values.displayDuration, 250)
  assert.deepEqual(config.validate({position:"bad",aliases:{ EN: "<b>" }}).errors, ["position","aliases.EN"])
  assert.deepEqual(config.validate(JSON.parse('{"profiles":{"__proto__":"hide"}}')).values.profiles, {})
  assert.deepEqual(model.labels({ layout: "<img src=x>" }, {}), ["IMG"])
})

test("cached event descriptions disambiguate variants without splitting commas", () => {
  const {descriptions} = model.catalog(`- layout: 'us'
  variant: ''
  brief: 'en'
  description: English (US)
- layout: 'us'
  variant: 'intl'
  brief: 'en'
  description: English (US, intl.)`)
  const k = {layout:"us,us",variant:",intl"}
  assert.equal(model.eventIndex(k, "English (US, intl.)", descriptions), 1)
  assert.equal(model.eventIndex(k, "Unknown", descriptions), -1)
  assert.equal(model.eventIndex({layout:"us,us"}, "English (US)", descriptions), -1)
})

test("app overrides take precedence over smart fullscreen and games", () => {
  const o = config.resolve(config.validate({
    smart:true, profiles:{"Steam_App_1":"classic", "OBS":"hide"}, games:"hide"
  }).values, "")
  assert.equal(config.profile(o, "steam_app_1", true), "classic")
  assert.equal(config.profile(o, "steam_app_2", false), "hide")
  assert.equal(config.profile(o, "obs", false), "hide")
  assert.equal(config.profile(o, "foot", false), "minimal")
  assert.equal(config.profile(o, "mpv", true), "micro")
  assert.equal(config.profile(o, "libreoffice-impress", true), "hide")
})

test("display overrides don't affect other monitors or the saved config", () => {
  const raw={margin:12, screens:{"DP-1":{position:"center",marginX:31}}}
  const overrides = config.resolve(raw,"DP-1")
  assert.deepEqual([overrides.position,overrides.marginX,overrides.marginY],["center",31,12])
  assert.equal(config.resolve(raw,"eDP-1").position,"bottom-right")
  assert.equal(raw.marginX,undefined)
})

test("rapid switches shorten travel and extend dwell within limits", () => {
  const o=config.resolve({},"")
  const times=[1,2,3,5].map(count=>config.timing(o,"dynamic",count))
  assert.ok(times[0].dwell < times[1].dwell && times[1].dwell < times[2].dwell)
  assert.ok(times[0].switchMs > times[1].switchMs && times[1].switchMs > times[2].switchMs)
  assert.equal(times[3].switchMs,0)
  assert.equal(config.timing({...o,adaptiveTimer:false},"micro",3).dwell,900)
})

test("the keyboard only displaces an indicator on its own edge", () => {
  const keyboard=[{namespace:"wvkbd",y:1380,h:300}]
  assert.equal(config.clearance(keyboard,{y:600},"bottom-left",1920,1080),300)
  assert.equal(config.clearance(keyboard,{y:600},"top",1920,1080),0)
})

test("all locales cover shared strings; Russian and English cover every panel action", () => {
  const directory = path.resolve(__dirname, "../i18n")
  const files = fs.readdirSync(directory).filter(name => name.endsWith(".json"))
  const registry = "/usr/share/omarchy/default/i18n/locales.json"
  const expected = fs.existsSync(registry) ? Object.keys(JSON.parse(fs.readFileSync(registry))) : ["en", "ru"]
  assert.ok(files.length >= 50)
  for (const locale of expected) assert.ok(files.includes(`${locale}.json`), locale)
  const keys = Object.keys(require("../i18n/en.json")).filter(key => !key.startsWith("lang."))
  for (const name of files) {
    const data = JSON.parse(fs.readFileSync(path.join(directory, name)))
    assert.ok(typeof data.layout === "string" && data.layout.trim(), name)
    for (const key of [...keys, "lang.EN", "lang.RU"]) {
      if (key.startsWith("panel.") && !["ru.json", "en.json"].includes(name)) continue
      assert.ok(data[key]?.trim(), name + key)
    }
  }
})

test("preset matching compares just the values each preset applies", () => {
  const config = require("../Config.js")
  for (const [name, values] of Object.entries(config.presets)) {
    const active = config.resolve({...values, size: 125, settingsLanguage: "en"}, "")
    assert.equal(config.matchingPreset(active), name)
    assert.equal(config.matchingPreset({...active, displayDuration: 1255}), "")
  }
})
