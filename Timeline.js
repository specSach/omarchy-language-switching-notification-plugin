// Oldest first, at most three rows. Visual order is fixed by the view.
// Refreshing one deadline never extends the lifetime of a sibling.
function live(rows, now) {
  return rows.filter(row => row.until > now)
}

function update(rows, kinds, now, duration, options) {
  let next = live(rows, now)
  for (const kind of kinds) {
    next = next.filter(row => {
      if (row.kind === kind) return false
      if (kind === "layout" || row.kind === "layout") return options.combineLayout
      return options.combineLocks
    })
    next.push({kind, until: now + duration})
  }
  return next
}

// One scheduler for all outputs. Keep the final rows for the exit animation.
function view(previous, name, keys, now, duration, options, expand) {
  const rows = update(previous?.active === false ? [] : previous?.rows || [], keys, now, duration, options)
  if (!rows.length) return null
  const until = Math.max(...rows.map(row => row.until))
  const collapseAt = keys.includes("layout") ? (expand ? now + duration - (duration > 500 ? 240 : 0) : 0)
    : previous?.collapseAt || 0
  return {name, rows, until, dwell: until-now, collapseAt, active:true, expanded:collapseAt > now,
    tag:!!previous?.tag && !keys.includes("layout") && rows.some(r => r.kind === "layout")}
}

// Keep inactive rows available to the renderer during the exit, never to the scheduler.
function typing(view, options, edited, canTag, now) {
  if (!view.active || !options.hideOnType || (options.typingTrigger === "edits" && !edited)
      || !view.rows.some(r => r.kind === "layout")) return view
  if (options.typingEffect === "collapseTag" && canTag)
    return view.tag ? view : Object.assign({},view,{tag:true})
  const rows = live(view.rows,now).filter(r => r.kind !== "layout")
  if (!rows.length) return Object.assign({},view,{active:false,typingExit:options.typingEffect})
  const until = Math.max(...rows.map(r => r.until))
  return {name:view.name,rows,until,dwell:until-now,expanded:false,collapseAt:0,active:true,layoutExit:options.typingEffect}
}

function advance(views, now) {
  return views.map(v => Object.assign({},v,v.until <= now ? {active:false}
    : {rows:live(v.rows,now),expanded:v.collapseAt > now}))
}

function deadline(views) {
  let next = Infinity
  for (const v of views) if (v.active) {
    if (v.expanded) next = Math.min(next,v.collapseAt)
    for (const row of v.rows) next = Math.min(next,row.until)
  }
  return next
}

if (typeof module !== "undefined") module.exports = { live, update, view, advance, deadline, typing }
