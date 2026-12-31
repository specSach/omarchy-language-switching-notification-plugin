// The same schema validates manual edits, imports, IPC and the settings UI.
const styles = ["dynamic", "classic", "minimal", "typography", "micro"]
const materials = ["system", "solid", "glass", "soft", "accent"]
const positions = ["top-left", "top", "top-right", "left", "center", "right", "bottom-left", "bottom", "bottom-right"]
const presets = {
  balanced: { style: "dynamic", material: "system", motion: "liquid", displayDuration: 900, adaptiveTimer: true, adaptiveSpeed: true },
  subtle: { style: "minimal", material: "soft", motion: "slide", displayDuration: 750, adaptiveTimer: false },
  focus: { style: "micro", material: "solid", motion: "roll", displayDuration: 650, adaptiveTimer: false },
  original: { style: "classic", material: "system", motion: "slide", displayDuration: 1100, adaptiveTimer: false, adaptiveSpeed: false }
}
const choices = { style: styles, position: positions, material: materials, motion: ["liquid", "slide", "roll", "fade"],
  fullscreen: ["inherit", "micro", "hide"], games: ["inherit", "micro", "hide"],
  uiLanguage: ["system", "ru", "en"], settingsLanguage: ["ru", "en"] }
const numbers = {
  margin: [20, 0, 96], marginX: [20, 0, 96], marginY: [20, 0, 96], size: [100, 75, 150],
  displayDuration: [900, 250, 10000], maxVisibleLayouts: [4, 1, 4], animationIn: [170, 0, 280],
  animationOut: [110, 0, 280], animationSwitch: [190, 0, 280], lockDuration: [1200, 250, 10000]
}
const switches = {
  showIcon: true, showLabel: true, showAllLayouts: true, activeMonitorOnly: true, showOnStartup: false,
  followSystemCorners: true, animationsEnabled: true, adaptiveTimer: true, adaptiveSpeed: true,
  progress: false, smart: false, capsLock: true, numLock: true, avoidOverlaps: true,
  lockColors: true, combineLocks: true, layoutLocks: false,
  combineLayout: true, rowMotion: true, smoothResize: true, fadeNames: true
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
    if (nested && (k === "uiLanguage" || k === "settingsLanguage")) errors.push(k)
    else if (has(choices, k) && choices[k].includes(value)) out[k] = value
    else if (has(switches, k) && typeof value === "boolean") out[k] = value
    else if (has(numbers, k) && Number.isFinite(value)) {
      const [, low, high] = numbers[k]
      out[k] = Math.max(low, Math.min(high, Math.round(value)))
      if (value !== out[k]) errors.push(k)
    } else if (k === "monitor" && !nested && typeof value === "string" && /^[\w.:-]{0,80}$/.test(value)) out[k] = value
    else if (["aliases", "colors", "profiles", "screens"].includes(k) && !nested && record(value)) {
      const map = {}
      const keys = Object.keys(value)
      if (keys.length > 128) errors.push(k)
      for (const name of keys.slice(0, 128)) {
        const v = value[name]
        if (!/^[\w. :+-]{1,100}$/.test(name) || name in Object.prototype) errors.push(k)
        else if (k === "aliases" && typeof v === "string" && /^[^<>\s\x00-\x1f]{1,5}$/.test(v)) map[name.toUpperCase()] = v
        else if (k === "colors" && typeof v === "string" && /^#[\da-f]{6}$/i.test(v)) map[name.toUpperCase()] = v
        else if (k === "profiles" && (styles.includes(v) || v === "hide")) map[name.toLowerCase()] = v
        else if (k === "screens" && record(v)) map[name] = clean(v, errors, true)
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
function resolve(raw, output) {
  const data = Object.assign({}, raw, raw.screens?.[output] || {})
  const o = Object.assign({ monitor: "", profiles: {}, colors: {}, aliases: {}, screens: {} }, switches, data)
  for (const key of Object.keys(choices)) if (!o[key]) o[key] = choices[key][0]
  if (!data.position) o.position = "bottom-right"
  for (const key of Object.keys(numbers)) if (!has(data, key)) o[key] = numbers[key][0]
  if (!has(data, "marginX")) o.marginX = o.margin
  if (!has(data, "marginY")) o.marginY = o.margin
  if (!o.showAllLayouts) o.maxVisibleLayouts = 1
  return o
}
function matchingPreset(options) {
  return Object.keys(presets).find(name =>
    Object.entries(presets[name]).every(([key, value]) => options[key] === value)) || ""
}
function profile(o, app, fullscreen) {
  const id = String(app || "").toLowerCase()
  if (has(o.profiles, id)) return o.profiles[id]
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
if (typeof module !== "undefined") module.exports = { parse, validate, resolve, profile, timing, clearance, presets, matchingPreset }
