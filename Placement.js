// All geometry is in logical pixels relative to the usable monitor area.
function limit(value, extent) { return Math.max(0, Math.min(value, Math.max(0, extent))) }
function percent(value, extent) {
  return extent > 0 ? Math.round(limit(value, extent) * 1000000 / extent) / 10000 : 50
}
function snap(value, extent, threshold) {
  const clamped = limit(value, extent)
  const nearest = Math.round(clamped / Math.max(1, extent) * 2) * extent / 2
  return Math.abs(clamped - nearest) <= threshold ? nearest : clamped
}
function overlaps(a, b) {
  return a.x < b.x+b.w && b.x < a.x+a.w && a.y < b.y+b.h && b.y < a.y+a.h
}
function avoid(point, width, height, w, h, blocks) {
  const fit = (x,y) => ({x:Math.round(limit(x,width-w)), y:Math.round(limit(y,height-h)), w,h})
  const start = fit(point.x,point.y)
  if (!blocks.some(b => overlaps(start,b))) return start
  // The closest valid solution touches an obstacle edge or the desired axis.
  const xs = [start.x], ys = [start.y]
  for (const b of blocks) {
    xs.push(Math.floor(b.x-w), Math.ceil(b.x+b.w))
    ys.push(Math.floor(b.y-h), Math.ceil(b.y+b.h))
  }
  let best = start, cost = Infinity
  for (const x of xs) for (const y of ys) {
    const candidate = fit(x,y)
    const distance = (candidate.x-start.x)**2 + (candidate.y-start.y)**2
    if (distance < cost && !blocks.some(b => overlaps(candidate,b))) {
      best = candidate
      cost = distance
    }
  }
  // With no legal location, prefer a visible, bounded card.
  return best
}
function place(o, width, height, w, h, pointer, caret, extra, scale, placement, win, previous) {
  const dx = width - w, dy = height - h, pos = o.position
  const inside = p => p && p.x >= 0 && p.y >= 0 && p.x < width && p.y < height
  const mode = placement || o.placement
  const anchor = mode === "pointer" ? pointer : mode === "caret" ? caret : null
  let x = pos.endsWith("left") ? o.marginX*scale : pos.endsWith("right") ? dx-o.marginX*scale : dx/2
  let y = pos.startsWith("top") ? o.marginY*scale : pos.startsWith("bottom") ? dy-o.marginY*scale : dy/2
  if (mode === "window" && win && overlaps(win,{x:0,y:0,w:width,h:height})) {
    x = win.x + (pos.endsWith("left") ? o.marginX*scale : pos.endsWith("right") ? win.w-w-o.marginX*scale : (win.w-w)/2)
    y = win.y + (pos.startsWith("top") ? o.marginY*scale : pos.startsWith("bottom") ? win.h-h-o.marginY*scale : (win.h-h)/2)
  } else if (mode === "free") {
    x = dx * o.freeX/100
    y = dy * o.freeY/100
  } else if (inside(anchor)) {
    const gap = o.pointerGap*scale, line = anchor.h || 0
    let side = o.side === "auto" ? (anchor.y + line + gap <= dy ? "below" : "above") : o.side
    if (o.side === "auto" && (o.smartSide || o.placement === "adaptive")) {
      const bounds = win && overlaps(win,{x:anchor.x,y:anchor.y,w:1,h:1}) ? win : {x:0,y:0,w:width,h:height}
      const room = {above:anchor.y-Math.max(0,bounds.y)-h-gap,below:Math.min(height,bounds.y+bounds.h)-anchor.y-h-gap-line,
        left:anchor.x-Math.max(0,bounds.x)-w-gap,right:Math.min(width,bounds.x+bounds.w)-anchor.x-w-gap}
      if (mode === "pointer" && previous) {
        const vx = anchor.x-previous.x, vy = anchor.y-previous.y
        if (Math.abs(vx)+Math.abs(vy)>6) room[Math.abs(vx)>Math.abs(vy) ? vx>0?"right":"left" : vy>0?"below":"above"] = -Infinity
      }
      const order = mode === "caret" ? ["above","below","right","left"] : ["below","above","right","left"]
      if (mode === "caret" && previous) {
        // Keep a line of clearance before switching back near the top edge.
        const slack = Math.min(24*scale,Math.max(line,8*scale))
        if (room.above < slack && room.below >= 0 && previous.y < Math.max(0,bounds.y)+h+gap+slack)
          order.unshift("below")
        const dx = anchor.x-previous.x, dy = anchor.y-previous.y
        if (Math.abs(dy) >= Math.max(1,line/2) && Math.abs(dx) > line)
          order.unshift(dy > 0 ? "above" : "below")
        else if (dx > 0) {
          order.splice(order.indexOf("right"),1)
          order.push("right")
        }
      }
      side = order.find(k => room[k] >= 0) || side
    }
    // Prefer the opposite side to clamping the card over its own anchor.
    if (side === "right" && anchor.x + gap > dx && anchor.x >= w + gap) side = "left"
    else if (side === "left" && anchor.x < w + gap && anchor.x + gap <= dx) side = "right"
    else if (side === "above" && anchor.y < h + gap && anchor.y + line + gap <= dy) side = "below"
    else if (side === "below" && anchor.y + line + gap > dy && anchor.y >= h + gap) side = "above"
    if (side === "left" || side === "right") {
      x = side === "left" ? anchor.x - gap - w : anchor.x + gap
      y = anchor.y + (line-h)/2
    } else {
      x = anchor.x - w/2
      y = side === "above" ? anchor.y - gap - h : anchor.y + gap + line
    }
  }
  const blocks = o.zones.map(r => ({x:r.x*width/100, y:r.y*height/100, w:r.w*width/100, h:r.h*height/100}))
  if (o.avoidPointer && inside(pointer)) blocks.push({x:pointer.x-20,y:pointer.y-20,w:40,h:40})
  if (inside(anchor)) blocks.push({x:anchor.x-2,y:anchor.y-2,w:4,h:(anchor.h || 0)+4})
  return avoid({x,y}, width,height,w,h,blocks.concat(extra || []))
}
if (typeof module !== "undefined") module.exports = { limit, percent, snap, overlaps, place }
