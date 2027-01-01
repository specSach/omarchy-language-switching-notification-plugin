// Both sources report logical pixels. Qt/GTK on Wayland may provide only
// window-relative coordinates, or report those as SCREEN by mistake.
function point(p) {
  return Number.isFinite(p?.x) && Number.isFinite(p?.y) ? p : null
}
function fromAccess(info, win) {
  if (!win?.pid || info?.pid !== win.pid || !win.at || !win.size) return null
  const [x,y] = win.at, [w,h] = win.size
  const fits = p => point(p) && p.h > 0 && p.h < 500 && p.x >= x && p.y >= y
    && p.x < x+w && p.y < y+h
  const local = point(info.local)
  const translated = local && {x:x+local.x,y:y+local.y,h:local.h}
  if (fits(info) && (!local || info.x !== local.x || info.y !== local.y))
    return {x:info.x,y:info.y,h:info.h}
  return fits(translated) ? translated : null
}
function resolve(options, caret, recent, pointer, now) {
  const mode = options.placement
  if (mode === "adaptive" && caret) return "caret"
  if (mode === "adaptive" && pointer) return "pointer"
  if (mode === "adaptive") return "grid"
  if (mode === "pointer" && !pointer) return "hide"
  if (mode !== "caret") return mode
  if (caret) return "caret"
  const fallback = options.caretFallback
  if (fallback === "recent") return recent && now >= recent.time && now-recent.time <= 3000 ? "recent" : "grid"
  if (fallback === "pointer" && !pointer) return "grid"
  return fallback
}
function windowBox(win, screen, reserved) {
  if (!win?.at || !win?.size || !screen) return null
  const [x,y] = win.at, [w,h] = win.size
  if (![x,y,w,h].every(Number.isFinite) || w < 1 || h < 1) return null
  return {x:x-screen.x-reserved[0],y:y-screen.y-reserved[1],w,h}
}
// A point on a reserved bar still belongs to this monitor. Project it onto
// the usable edge instead of sending the card to the grid anchor.
function local(p, screen, reserved) {
  if (!p || !screen) return null
  const x = p.x-screen.x, y = p.y-screen.y
  if (x < 0 || y < 0 || x >= screen.width || y >= screen.height) return null
  return {x:Math.max(0,Math.min(x,screen.width-reserved[2]-1)-reserved[0]),
    y:Math.max(0,Math.min(y,screen.height-reserved[3]-1)-reserved[1]), h:p.h || 0}
}
if (typeof module !== "undefined") module.exports = {point,fromAccess,resolve,local,windowBox}
