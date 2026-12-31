// Hyprland's custom event identifies the key, not the keyboard. Compare each
// device with itself, never with the previous global value or the first row.
function same(a, b) {
  return !!a && !!b && a.name === b.name && a.address === b.address
}

function event(data) {
  const match = /^osd\.language_nt:(caps|num)(:up)?$/.exec(data)
  return match ? {kind: match[1], release: !!match[2]} : null
}

// Keep at most one outstanding transition per key. A release only completes
// the request; it must not reorder two keys pressed and released in a chord.
function enqueue(queue, input) {
  const previous = queue.find(item => item.kind === input.kind)
  if (input.release && previous)
    return queue.map(item => item === previous ? {kind: item.kind, release: true, tries: 0} : item)
  return queue.filter(item => item.kind !== input.kind).concat([Object.assign({tries: 0}, input)])
}

function reconcile(before, after, queue) {
  const changes = []
  const pending = []
  for (const item of queue) {
    const field = item.kind + "Lock"
    const changed = after.filter(k => {
      const old = before.find(p => same(p, k))
      return typeof old?.[field] === "boolean" && typeof k[field] === "boolean" && old[field] !== k[field]
    })
    if (changed.length && changed.every(k => k[field] === changed[0][field])) {
      changes.push({kind: item.kind, device: changed[0]})
    } else if (!changed.length && item.tries < (item.release ? 1 : 3)) {
      // Older press-only bindings need a short grace period for XKB unlock.
      pending.push(Object.assign({}, item, {tries: item.tries + 1}))
    }
  }
  return {changes, pending}
}

function presentation(changes, options, previous) {
  let result = previous
  for (const {kind, device} of changes) {
    if (!options[kind + "Lock"]) continue
    const both = options.combineLocks && same(result?.device, device)
      && (result.both || result.kind !== kind) && options.capsLock && options.numLock
    result = {kind, device, both}
  }
  return result === previous ? null : result
}

if (typeof module !== "undefined") module.exports = { same, event, enqueue, reconcile, presentation }
