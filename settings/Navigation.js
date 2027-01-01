// Each tab is [route, optional short label]. Keep legacy route names for
// search results, saved pages and the original Ctrl+1 … Ctrl+5 shortcuts.
const groups = [
  {label:"groupDesign", icon:"󰏘", tabs:[["appearance"],["palette","colorsNav"],["designer"]]},
  {label:"position", icon:"󰍹", tabs:[["position","screenNav"],["avoidance","avoidNav"],["screens","screensNav"]]},
  {label:"cursorNav", icon:"󰗧", tabs:[["cursor","inputNav"],["mini","tagNav"]]},
  {label:"effectsNav", icon:"󱖏", tabs:[["motion"],["tuning","tuningNav"],["sounds"]]},
  {label:"indicators", icon:"󰌌", tabs:[["indicators","locksNav"],["devices","devicesNav"],["bar"]]},
  {label:"automationNav", icon:"󰒓", tabs:[["behavior","rulesNav"],["apps"],["workspaces","workspaceNav"]]},
  {label:"profileList", icon:"󰕰", tabs:[["profileList","overviewNav"],["presets"],["gallery"]]},
  {label:"groupTools", icon:"󰔷", tabs:[["interfacePage"],["tools"],["about","updatesNav"]]}
]
const parents = {
  layouts:"appearance", compare:"appearance", zones:"avoidance", stream:"behavior",
  themes:"profileList", languages:"profileList", news:"about", wizard:"tools",
  history:"tools", stats:"tools", diagnostics:"tools", convert:"tools",
  changed:"interfacePage", recentChanges:"changed", favorites:"tools"
}
const essentials = ["style","size","placement","displayDuration","hideOnType",
                    "animationsEnabled","soundEnabled","capsLock","numLock"]

function groupFor(key) {
  while (parents[key]) key = parents[key]
  return groups.find(group => group.tabs.some(tab => tab[0] === key))
}
