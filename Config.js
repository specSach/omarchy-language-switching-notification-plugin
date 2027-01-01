// The same schema validates manual edits, imports, IPC and the settings UI.
const styles = ["dynamic", "classic", "minimal", "typography", "micro", "keycap", "underline", "status", "dot", "terminal", "split"]
const materials = ["system", "solid", "glass", "soft", "accent"]
const positions = ["top-left", "top", "top-right", "left", "center", "right", "bottom-left", "bottom", "bottom-right"]
const presets = {
  balanced: { style: "dynamic", material: "system", motion: "liquid", displayDuration: 900, adaptiveTimer: true, adaptiveSpeed: true },
  subtle: { style: "minimal", material: "soft", motion: "slide", displayDuration: 750, adaptiveTimer: false },
  focus: { style: "micro", material: "solid", motion: "roll", displayDuration: 650, adaptiveTimer: false },
  original: { style: "classic", material: "system", motion: "slide", displayDuration: 1100, adaptiveTimer: false, adaptiveSpeed: false }
}
const sounds = ["click", "key", "pop", "beep", "custom", "silent"]
const effects = ["auto", "slide", "zoom", "fade"]
const choices = { style: styles, position: positions, material: materials, motion: ["liquid", "slide", "roll", "fade"],
  placement: ["grid","free","pointer","caret"], side: ["auto","below","above","right","left"],
  caretFallback: ["pointer","recent","grid","free","hide"],
  enterEffect: effects, exitEffect: effects, direction: ["auto","up","down","left","right"],
  easing: ["standard","softCurve","linear","bezier"],
  layoutSound: sounds, capsSound: sounds, numSound: sounds, offSound: sounds,
  fullscreen: ["inherit", "micro", "hide"], games: ["inherit", "micro", "hide"],
  uiLanguage: ["system", "ru", "en"], settingsLanguage: ["ru", "en"] }
const numbers = {
  // Percentages with four decimal places keep individual pixels reachable on 8K screens.
  freeX: [50,0,100], freeY: [50,0,100], pointerGap: [14,0,96],
  opacity: [100,10,100], outlineWidth: [1,0,6], cornerSize: [10,0,48],
  paddingSize: [100,40,200], textSize: [100,75,150], iconSize: [100,60,160],
  zoom: [3,0,20], travel: [10,0,64], x1:[20,0,100], y1:[80,0,100], x2:[30,0,100], y2:[100,0,100],
  volume:[20,0,100], batteryThreshold:[20,5,90],
  margin: [20, 0, 96], marginX: [20, 0, 96], marginY: [20, 0, 96], size: [100, 75, 150],
  displayDuration: [900, 250, 10000], maxVisibleLayouts: [4, 1, 4], animationIn: [170, 0, 280],
  animationOut: [110, 0, 280], animationSwitch: [190, 0, 280], lockDuration: [1200, 250, 10000]
}
const switches = {
  autoCheck: true, snap: true, followPointer: false, avoidPointer: false, avoidNotices: false, avoidDock: true,
  avoidOsd: true, respectBar: true, customLook: false, hidden: false,
  soundEnabled: false, differentOff: false, scrollLock: false, insertMode: false,
  keyboardConnected: false, keyboardDisconnected: false, keyboardBattery: false, mouseBattery: false,
  showIcon: true, showLabel: true, showAllLayouts: true, activeMonitorOnly: true, showOnStartup: false,
  followSystemCorners: true, animationsEnabled: true, adaptiveTimer: true, adaptiveSpeed: true,
  progress: false, smart: false, capsLock: true, numLock: true, avoidOverlaps: true,
  lockColors: true, combineLocks: true, layoutLocks: false,
  combineLayout: true, rowMotion: true, smoothResize: true, fadeNames: true
}
const paints = ["backgroundColor","textColor","accentColor","borderColor"]
const maps = ["aliases","colors","titles","glyphs","profiles","screens","userPresets","themes"]
const globals = ["autoCheck","settingsLanguage","uiLanguage","monitor","activeMonitorOnly","showOnStartup","soundEnabled",
  "volume","layoutSound","capsSound","numSound","offSound","differentOff","customSound",
  "keyboardConnected","keyboardDisconnected","scrollLock","insertMode","keyboardBattery","mouseBattery","batteryThreshold"]
const icons = ["󰌌","󰍹","󰊗","󰆍","󰈙","󰖔","󰏘","󰒓","󰈹","󰘦","󰐊","󰍉"]
function validName(name) {
  return typeof name === "string" && name === name.trim() && /^[^<>/\\\x00-\x1f]{1,36}$/.test(name)
    && !(name in Object.prototype) && !has(presets, name)
}
function validZone(zone) {
  return record(zone) && Object.keys(zone).length === 4 && ["x","y","w","h"].every(k => Number.isFinite(zone[k]) && zone[k] >= 0)
    && zone.w >= 1 && zone.h >= 1 && zone.x + zone.w <= 100 && zone.y + zone.h <= 100
}
function record(x) { return !!x && typeof x === "object" && !Array.isArray(x) }
function has(x, key) { return Object.prototype.hasOwnProperty.call(x, key) }
function parse(text) {
  if (!text) return {}
  if (text.length > 65536) return null
  try {
    const raw = JSON.parse(text)
    return record(raw) ? raw : null
  } catch (_) { return null }
}
function clean(raw, errors, nested) {
  const out = {}
  if (!record(raw)) return out
  for (const k of Object.keys(raw)) {
    const value = raw[k]
    if (nested && globals.includes(k) && !(nested === "screens" && ["activeMonitorOnly","showOnStartup"].includes(k))) errors.push(k)
    else if (paints.includes(k) && typeof value === "string" && /^#[\da-f]{6}$/i.test(value)) out[k] = value
    else if (k === "zones" && Array.isArray(value) && value.length <= 8 && value.every(validZone)) out[k] = value
    else if (k === "customSound" && typeof value === "string" && /^[^<>\/\\\x00-\x1f]{1,72}\.wav$/i.test(value)) out[k] = value
    else if (k === "presetIcon" && nested === "userPresets" && icons.includes(value)) out[k] = value
    else if (has(choices, k) && choices[k].includes(value)) out[k] = value
    else if (has(switches, k) && typeof value === "boolean") out[k] = value
    else if (has(numbers, k) && Number.isFinite(value)) {
      const [, low, high] = numbers[k]
      const factor = k === "freeX" || k === "freeY" ? 10000 : 1
      out[k] = Math.max(low, Math.min(high, Math.round(value * factor) / factor))
      if (value !== out[k]) errors.push(k)
    } else if (k === "monitor" && !nested && typeof value === "string" && /^[\w.:-]{0,80}$/.test(value)) out[k] = value
    else if (maps.includes(k) && !nested && record(value)) {
      const map = {}
      const keys = Object.keys(value)
      if (keys.length > 128) errors.push(k)
      for (const name of keys.slice(0, 128)) {
        const v = value[name]
        if (k === "userPresets" && validName(name) && record(v)) map[name] = clean(v, errors, k)
        else if (!/^[\w. :+-]{1,100}$/.test(name) || name in Object.prototype || name.toLowerCase() in Object.prototype) errors.push(k)
        else if (k === "aliases" && typeof v === "string" && /^[^<>\s\x00-\x1f]{1,5}$/.test(v)) map[name.toUpperCase()] = v
        else if (k === "colors" && typeof v === "string" && /^#[\da-f]{6}$/i.test(v)) map[name.toUpperCase()] = v
        else if (k === "profiles" && (styles.includes(v) || v === "hide")) map[name.toLowerCase()] = v
        else if (k === "titles" && typeof v === "string" && /^[^<>\x00-\x1f]{1,32}$/.test(v)) map[name.toUpperCase()] = v
        else if (k === "glyphs" && icons.includes(v)) map[name.toUpperCase()] = v
        else if (["screens","profiles","themes"].includes(k) && record(v))
          map[k === "profiles" ? name.toLowerCase() : name] = clean(v, errors, k)
        else errors.push(k + "." + name)
      }
      out[k] = map
    } else errors.push(k)
  }
  return out
}
function validate(raw) {
  const errors = []
  if (!record(raw)) errors.push("JSON")
  return { values: clean(raw, errors, false), errors }
}
function rule(raw, app) {
  const key = String(app || "").toLowerCase()
  const value = has(raw.profiles || {}, key) ? raw.profiles[key] : null
  return record(value) ? value : value === "hide" ? {hidden:true} : value ? {style:value} : {}
}
function resolve(raw, output, app, theme) {
  const data = Object.assign({}, raw, raw.themes?.[theme || ""] || {}, raw.screens?.[output] || {}, rule(raw, app))
  const o = Object.assign({ monitor: "", zones: [], customSound: "custom.wav", capsSound:"key", numSound:"pop", offSound:"click" }, switches, data)
  for (const key of maps) if (!has(data, key)) o[key] = {}
  for (const key of Object.keys(choices)) if (!o[key]) o[key] = choices[key][0]
  if (!data.position) o.position = "bottom-right"
  for (const key of Object.keys(numbers)) if (!has(data, key)) o[key] = numbers[key][0]
  if (!has(data, "marginX")) o.marginX = o.margin
  if (!has(data, "marginY")) o.marginY = o.margin
  return o
}
function snapshot(o) {
  const result = {}
  for (const key of [...Object.keys(choices), ...Object.keys(numbers), ...Object.keys(switches), ...paints, "zones"]) {
    if (has(o,key) && !globals.includes(key) && !["hidden","margin","smart","fullscreen","games"].includes(key)) result[key] = o[key]
  }
  return result
}
function presetData(o, name) {
  const item = has(presets, name) ? presets[name] : o.userPresets[name]
  if (!item || !record(item)) return null
  const result = Object.assign({}, item)
  delete result.presetIcon
  return result
}
function curve(o) {
  if (o.easing === "bezier") return [o.x1/100,o.y1/100,o.x2/100,o.y2/100,1,1]
  return o.easing === "linear" ? [0,0,1,1,1,1] : o.easing === "softCurve" ? [0.35,0,0.2,1,1,1] : [0.22,0.75,0.32,1,1,1]
}
function matchingPreset(options) {
  for (const name of Object.keys(options.userPresets || {})) {
    const data = presetData(options, name)
    if (Object.keys(data).length && Object.keys(data).every(k => JSON.stringify(data[k]) === JSON.stringify(options[k]))) return name
  }
  return Object.keys(presets).find(name =>
    Object.entries(presets[name]).every(([key, value]) => options[key] === value)) || ""
}
function profile(o, app, fullscreen) {
  const id = String(app || "").toLowerCase()
  if (o.hidden) return "hide"
  if (has(o.profiles, id)) {
    const override = rule(o, id)
    return override.hidden ? "hide" : override.style || o.style
  }
  if (/^(steam_app_|gamescope|steamgame|lutris|wine.*\.exe)/.test(id)) {
    if (o.games !== "inherit") return o.games
    if (o.smart) return "micro"
  }
  if (fullscreen && o.fullscreen !== "inherit") return o.fullscreen
  if (!o.smart) return o.style
  if (fullscreen && /impress|powerpoint|soffice|libreoffice/.test(id)) return "hide"
  if (fullscreen) return "micro"
  if (/^(foot|kitty|alacritty|org\.wezfurlong\.wezterm|com\.mitchellh\.ghostty|code|code-oss|cursor|dev\.zed\.zed)$/.test(id)) return "minimal"
  if (/telegram|firefox|chrom(e|ium)|brave/.test(id)) return "dynamic"
  return o.style
}
function timing(o, style, count) {
  const factor = !o.adaptiveSpeed ? 1 : count >= 5 ? 0 : count >= 3 ? 0.48 : count === 2 ? 0.78 : 1
  const dwell = !o.adaptiveTimer ? o.displayDuration : count >= 3 ? o.displayDuration + 500
    : count === 2 ? o.displayDuration + 200 : style === "micro" ? Math.round(o.displayDuration * 0.72) : o.displayDuration
  return { dwell: Math.max(250, Math.min(10000, dwell)), switchMs: Math.round(o.animationSwitch * factor) }
}
// Non-exclusive layer surfaces such as virtual keyboards don't reserve space.
function clearance(layers, monitor, position, width, height) {
  const row = position.startsWith("top") ? "top" : position.startsWith("bottom") ? "bottom" : ""
  let gap = 0
  for (const layer of layers) {
    const name = String(layer.namespace)
    if (/osk|wvkbd|squeekboard|onboard|maliit|virtual-keyboard/i.test(name)) {
      const y = layer.y - monitor.y
      if ((row === "bottom" && y + layer.h >= height - 2) || (row === "top" && y <= 2))
        gap = Math.max(gap, Math.min(layer.h, height * 0.65))
    } else if (name === "omarchy-osd" && layer.w >= width - 2 && layer.h >= height - 2 && position === "bottom") {
      gap = Math.max(gap, Math.round(height * 0.2))
    }
  }
  return gap
}
if (typeof module !== "undefined") module.exports = { parse, validate, resolve, profile, timing, clearance, presets, matchingPreset, snapshot, rule, presetData, curve, styles }
