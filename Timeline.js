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

if (typeof module !== "undefined") module.exports = { live, update }
