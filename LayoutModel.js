// Keep device selection independent of the order returned by hyprctl. The
// "main" keyboard is often an input method or a power button.
function keyboards(devices) {
  const auxiliary = /^(hl-virtual-keyboard|power-button|sleep-button|lid-switch|video-bus|intel-hid-events)|(-wmi-hotkeys|-wireless-radio-control)(-\d+)?$/
  return devices.filter(k => k && k.name && k.layout && !auxiliary.test(k.name))
}

function choose(devices, name) {
  return devices.find(k => k.name === name)
    || devices.find(k => k.active_layout_index > 0) || devices[0]
}

// A switch from the bar can move every keyboard. Compare each physical
// keyboard to its own previous state, then publish just the last change.
function change(previous, devices, events) {
  for (let i = events.length - 1; i >= 0; --i) {
    const name = events[i]
    const before = previous.find(k => k.name === name)
    const after = devices.find(k => k.name === name)
    if (before && after && before.layout === after.layout && before.variant === after.variant
        && before.active_layout_index !== after.active_layout_index) return after
  }
  return null
}

// xkbcli prints a block for each layout/variant. Only the brief is needed;
// descriptions are not stable identifiers and can contain commas.
function catalog(text) {
  const table = {}, descriptions = {}
  let layout = "", variant = ""
  for (const line of text.split("\n")) {
    if (line.startsWith("- ")) { layout = ""; variant = "" }
    if (layout && line.startsWith("  description: ")) descriptions[layout + ":" + variant] = line.slice(15)
    const field = /^(?:- |  )(layout|variant|brief): '([a-zA-Z0-9_+-]*)'$/.exec(line)
    if (!field) continue
    if (field[1] === "layout") layout = field[2]
    if (field[1] === "variant") variant = field[2]
    if (field[1] === "brief" && layout && field[2])
      table[layout + ":" + variant] = field[2].split("-")[0].toUpperCase().slice(0, 3)
  }
  return { table, descriptions }
}

function briefs(text) { return catalog(text).table }

function keys(k) {
  const variants = (k.variant || "").split(",")
  return k.layout.split(",").map((layout, i) => layout + ":" + (variants[i] || ""))
}

// Never infer a group from the label alone: two variants may have the same
// description. In that case the compositor snapshot remains authoritative.
function eventIndex(k, description, descriptions) {
  const names = keys(k).map(key => descriptions[key])
  const index = names.indexOf(description)
  return index >= 0 && names.lastIndexOf(description) === index ? index : -1
}

function labels(k, table) {
  if (!k) return []
  const layouts = k.layout.split(",")
  const variants = (k.variant || "").split(",")
  const codes = layouts.map(code => code.replace(/[^a-z0-9]/gi, "").slice(0, 3).toUpperCase() || "?")
  const names = layouts.map((code, i) => table[code + ":" + (variants[i] || "")]
    || table[code + ":"] || (code === "us" ? "EN" : codes[i]))
  // Distinguish e.g. US/GB, then number repeated variants of the same layout.
  const unique = names.map((value, i) => names.indexOf(value) === names.lastIndexOf(value) ? value : codes[i])
  return unique.map((value, i) => unique.indexOf(value) === unique.lastIndexOf(value)
    ? value : value.slice(0, 2) + unique.slice(0, i + 1).filter(v => v === value).length)
}

function inputLabel(state, table) {
  const current = state.current || ""
  if (!current) return ""
  if (current.startsWith("keyboard-")) {
    // Omarchy uses the first direct-input method for Hyprland's XKB group.
    // Other Fcitx keyboard methods can have a different layout of their own.
    const primary = (state.methods || []).find(id => id.startsWith("keyboard-"))
    if (!primary || current === primary) return ""
    const parts = current.split("-")
    return labels({layout: parts[1], variant: parts.slice(2).join("-")}, table)[0]
  }
  return String(state.label || state.language || state.name || current).trim().slice(0, 3)
}

if (typeof module !== "undefined") module.exports = { keyboards, choose, change, catalog, briefs, keys, eventIndex, labels, inputLabel }
