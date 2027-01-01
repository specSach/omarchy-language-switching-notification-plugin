function quiet(o, recording, dnd) {
  const stream = o.streaming || (o.autoRecord && recording)
  const modes = [stream ? o.streamMode : "inherit",dnd ? o.dndMode : "inherit"]
  return {mute:(stream && o.streamMute) || modes.some(x => ["mute","hide","essential"].includes(x)),
    essentials:modes.includes("essential"), other:modes.includes("otherMonitor"),
    style:modes.includes("hide") ? "hide" : modes.includes("micro") ? "micro" :
      modes.includes("streamStyle") ? o.recordingStyle : ""}
}
function key(o, app, address) {
  if (!app || o.preference === "exclude" || o.memory === "disabled") return ""
  return o.memory === "window" ? (address ? "w:"+address : "") : "a:"+app.toLowerCase()
}
function wanted(o, layouts, memory, id) {
  if (o.preference === "exclude") return -1
  const code = o.preference === "force" ? o.preferred : id && memory[id]
  return code ? layouts.indexOf(code) : -1
}
function commands(devices, selected, index) {
  if (!selected || !Number.isInteger(index) || index < 0 || index >= selected.layout.split(",").length) return []
  const compatible = devices.filter(k => k.layout === selected.layout && (k.variant || "") === (selected.variant || "")
    && /^[a-zA-Z0-9._:+-]+$/.test(k.name || ""))
  return compatible.map(k => "switchxkblayout "+k.name+" "+index)
}
function day(time) {
  const d = new Date(time)
  return [d.getFullYear(),String(d.getMonth()+1).padStart(2,"0"),String(d.getDate()).padStart(2,"0")].join("-")
}
function count(days, time, kind, code, seconds) {
  const date = day(time)
  const row = days[date] || {layout:0,caps:0,num:0,hours:Array(24).fill(0),time:{},switches:{}}
  if (kind) row[kind]++
  if (kind === "layout") row.hours[new Date(time).getHours()]++
  if (/^[A-Z0-9_+-]{1,12}$/.test(code)) {
    if (kind === "layout") row.switches[code] = (row.switches[code] || 0)+1
    if (seconds > 0) row.time[code] = (row.time[code] || 0)+seconds
  }
  days[date] = row
  for (const old of Object.keys(days).sort().slice(0,-31)) delete days[old]
  return Object.assign({},days)
}
function totals(days, n, now) {
  const sum = {layout:0,caps:0,num:0,hours:Array(24).fill(0),time:{},switches:{},daily:[]}
  const date = new Date(now)
  for(let i=0;i<n;++i) {
    const r = days[day(date)]
    sum.daily.unshift(r?.layout || 0)
    if (r) {
      for (const type of ["layout","caps","num"]) sum[type] += r[type]
      for (const type of ["time","switches"]) for(const k of Object.keys(r[type]))
        sum[type][k] = (sum[type][k] || 0)+r[type][k]
      r.hours.forEach((v,j) => sum.hours[j]+=v)
    }
    date.setDate(date.getDate()-1)
  }
  return sum
}
if (typeof module !== "undefined") module.exports = {quiet,key,wanted,commands,day,count,totals}
