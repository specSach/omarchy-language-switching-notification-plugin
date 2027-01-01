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
  const rows = update(previous?.rows || [], keys, now, duration, options)
  if (!rows.length) return null
  const until = Math.max(...rows.map(row => row.until))
  const collapseAt = keys.includes("layout") ? (expand ? now + duration - (duration > 500 ? 240 : 0) : 0)
    : previous?.collapseAt || 0
  return {name, rows, until, dwell: until-now, collapseAt, active:true, expanded:collapseAt > now}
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

if (typeof module !== "undefined") module.exports = { live, update, view, advance, deadline }
