import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import "." as Local
import "Config.js" as Config
import "Placement.js" as Placement
import "Anchors.js" as Anchors

PanelWindow {
  id: panel
  required property var controller
  required property bool requested
  readonly property var options: controller.forOutput(screen?.name || "")
  readonly property string mode: controller.modeFor(options)
  readonly property var view: controller.viewFor(screen?.name || "")
  readonly property var visibleRows: view?.rows.map(row => row.kind) || []
  readonly property string placement: controller.sensors.placement(options)
  readonly property bool waiting: controller.sensors.firstFrame && (["pointer","caret","adaptive"].includes(options.placement) || options.miniEnabled)
  readonly property var caretPoint: localPoint(controller.sensors.caret)
  readonly property bool collapsed: !!view?.tag && visibleRows.includes("layout")
  readonly property bool mini: (options.miniEnabled || collapsed) && !!caretPoint && visibleRows.includes("layout") && !controller.automation.policy.other
  readonly property bool onlyMini: controller.typingPreview || (mini && options.miniReplace && visibleRows.length === 1)
  readonly property bool opened: requested && !waiting && placement !== "hide" && mode !== "hide" && visibleRows.length > 0
  readonly property bool floating: options.miniEnabled || (options.hideOnType && options.typingEffect === "collapseTag")
    || options.placement !== "grid" || options.zones.length > 0 || options.avoidPointer || options.avoidNotices
  readonly property var reserved: options.respectBar && screen ? Hyprland.monitorFor(screen)?.lastIpcObject?.reserved || [0,0,0,0] : [0,0,0,0]
  readonly property string position: options.position
  readonly property bool topEdge: position.startsWith("top")
  readonly property bool bottomEdge: position.startsWith("bottom")
  readonly property bool leftEdge: position.endsWith("left")
  readonly property bool rightEdge: position.endsWith("right")
  readonly property int travel: Style.space(options.travel)
  readonly property var dock: controller.dock
  // Follow Omarchy's icon, inset and gap metrics, including text scaling.
  readonly property int shelf: options.avoidOverlaps && options.avoidDock && dock.visibility && dock.visibility !== "off"
    ? Math.round(36 * Style.fontScale) + 2 * Style.spacing.md + Style.spacing.xs : 0
  readonly property int extra: {
    if (!options.avoidOverlaps || !screen) return 0
    const levels = controller.overlayLayers[screen.name]?.levels
    if (!levels) return 0
    return Config.clearance([...(levels["2"] || []), ...(levels["3"] || [])].filter(l => options.avoidOsd || l.namespace !== "omarchy-osd"),
      screen, position, screen.width, screen.height)
  }
  readonly property int gapX: Style.space(options.marginX) + (dock.position === (leftEdge ? "left" : "right") ? shelf : 0)
  readonly property int gapY: Style.space(options.marginY) + Math.max(extra, dock.position === (topEdge ? "top" : "bottom") ? shelf : 0)
  property real progress: 0
  property string effect: "auto"
  function localPoint(point) {
    return Anchors.local(point,screen,reserved)
  }
  readonly property var blocks: {
    const result = []
    if (!floating || !screen) return result
    const info = controller.sensors.notices
    if (options.avoidNotices && info.toasts > 0 && info.notificationDisplays?.includes(screen.name)) {
      const zoneWidth = Math.min(width,Style.space(460))
      result.push({x:width-zoneWidth,y:0,w:zoneWidth,h:Math.min(height,Style.space(140*info.toasts))})
    }
    if (options.avoidOverlaps) {
      const levels = controller.overlayLayers[screen.name]?.levels || {}
      for (const l of [...(levels["2"] || []), ...(levels["3"] || [])]) {
        if (/osk|wvkbd|squeekboard|onboard|maliit|virtual-keyboard/i.test(l.namespace)) {
          result.push({x:l.x-screen.x-reserved[0],y:l.y-screen.y-reserved[1],w:l.w,h:l.h})
        } else if (options.avoidOsd && l.namespace === "omarchy-osd" && l.w >= width-2 && l.h >= height-2) {
          result.push({x:width*0.3,y:height*0.8,w:width*0.4,h:height*0.2})
        }
      }
      if (shelf) {
        const vertical = dock.position === "left" || dock.position === "right"
        result.push({x:dock.position === "right" ? width-shelf : 0, y:dock.position === "bottom" ? height-shelf : 0,
          w:vertical ? shelf : width,h:vertical ? height : shelf})
      }
    }
    return result
  }
  function animate() {
    motion.stop()
    const typingExit = !opened && controller.viewFor(screen?.name || "")?.typingExit
    effect = opened ? options.enterEffect : typingExit ? "fade" : options.exitEffect
    const enter = controller.lockKind ? Math.min(160, options.animationIn) : options.animationIn
    const exit = typingExit ? (typingExit === "quickFade" ? 60 : 0) : options.animationOut
    const duration = options.animationsEnabled && !Style.reduceMotion ? Style.duration(opened ? enter : exit) : 0
    if (!duration) { progress = opened ? 1 : 0; return }
    motion.duration = duration
    motion.to = opened ? 1 : 0
    motion.start()
  }
  property bool ready: false
  Component.onCompleted: { ready = true; if (opened) animate() }
  onOpenedChanged: if (ready) animate()
  NumberAnimation {
    id: motion; target: panel; property: "progress"
    easing.type: Easing.Bezier
    easing.bezierCurve: Config.curve(panel.options)
  }
  visible: !waiting && placement !== "hide" && (opened || progress > 0)
  color: "transparent"
  WlrLayershell.namespace: floating ? "language-nt-overlay" : "omarchy-osd"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}
  exclusionMode: options.respectBar ? ExclusionMode.Normal : ExclusionMode.Ignore
  exclusiveZone: 0
  anchors {
    right: panel.floating || panel.rightEdge; left: panel.floating || panel.leftEdge
    bottom: panel.floating || panel.bottomEdge; top: panel.floating || panel.topEdge
  }
  margins {
    right: !panel.floating && panel.rightEdge ? panel.gapX : 0
    left: !panel.floating && panel.leftEdge ? panel.gapX : 0
    bottom: !panel.floating && panel.bottomEdge ? Math.max(0, panel.gapY - panel.travel) : 0
    top: !panel.floating && panel.topEdge ? Math.max(0, panel.gapY - panel.travel) : 0
  }
  // The card morphs inside a stable, click-through layer. No Wayland resize
  // round trip per animation frame and no clipping when the pill stretches.
  implicitWidth: Math.max(1, Math.min(Style.space(560), (screen?.width || 800) - 2 * gapX))
  implicitHeight: Math.min(Style.space(250), screen?.height || 260)
  Local.LayoutIndicator {
    id: card
    visible: !panel.onlyMini && rows.length > 0
    warning: !host.previewing && hasLayout ? host.automation.warning : ""
    readonly property var host: panel.controller
    options: panel.options
    mode: panel.mode
    layoutExit: panel.collapsed ? "instant" : panel.view?.layoutExit || ""
    labels: host.codes
    selection: host.selection
    translations: host.translations
    languageNames: host.languageNames
    expanded: !!panel.view?.expanded
    streak: host.streak
    rows: panel.collapsed ? panel.visibleRows.filter(k => k !== "layout") : panel.visibleRows
    caps: rows.includes("caps") ? !!host.lockCard?.device.capsLock : host.caps
    num: rows.includes("num") ? !!host.lockCard?.device.numLock : host.num
    animate: panel.opened && panel.progress > 0
    sequence: host.sequence
    dwell: panel.view?.dwell || 900
    opacity: panel.progress * remainingOpacity
    transformOrigin: Item.TopLeft
    readonly property real fit: Math.min(1, parent.width/Math.max(1,width),parent.height/Math.max(1,height))
    readonly property bool automatic: panel.effect === "auto" && options.motion !== "fade"
    readonly property real offset: automatic || panel.effect === "slide" ? panel.travel * (1-panel.progress) : 0
    readonly property string direction: options.direction !== "auto" ? options.direction : panel.topEdge ? "up" : "down"
    scale: fit * (1 - (automatic || panel.effect === "zoom" ? options.zoom/100 * (1-panel.progress) : 0))
    readonly property real gap: Math.min(panel.gapY, panel.travel)
    readonly property var point: !panel.floating ? ({
      x:panel.leftEdge ? 0 : panel.rightEdge ? parent.width-width*fit : (parent.width-width*fit)/2,
      y:panel.topEdge ? gap : panel.bottomEdge ? parent.height-height*fit-gap : (parent.height-height*fit)/2
    }) : Placement.place(options,parent.width,parent.height,width*fit,height*fit,
      panel.localPoint(host.sensors.pointer),panel.localPoint(panel.placement === "recent" ? host.sensors.recent : host.sensors.caret),
      panel.blocks,Style.fontScale,panel.placement === "recent" ? "caret" : panel.placement,
      Anchors.windowBox(host.sensors.window,panel.screen,panel.reserved),
      panel.localPoint(panel.placement === "caret" ? host.sensors.previousCaret : host.sensors.previousPointer))
    property real px: point.x
    property real py: point.y
    component Glide: NumberAnimation {
      duration: card.moving && panel.progress === 1 && panel.placement === "pointer" && card.options.followPointer
        && !card.host.sensors.pending ? Style.duration(65) : 0
      easing.type: Easing.OutCubic
    }
    Behavior on px { Glide {} }
    Behavior on py { Glide {} }
    x: Math.round(px + width*(fit-scale)/2 + offset*(direction === "left" ? -1 : direction === "right" ? 1 : 0))
    y: Math.round(py + height*(fit-scale)/2 + offset*(direction === "up" ? -1 : direction === "down" ? 1 : 0))
  }
  Loader {
    active: panel.mini && panel.visible && (panel.collapsed || !(panel.options.miniHide && panel.controller.sensors.moved))
    opacity: panel.progress
    sourceComponent: Local.MiniTag {
      options: panel.options
      code: panel.controller.codes[panel.controller.selection] || ""
      readonly property var point: Placement.place(Object.assign({},options,{side:"below",smartSide:false,pointerGap:options.miniGap}),
        panel.width,panel.height,width,height,null,panel.caretPoint,panel.blocks.concat(card.visible ?
          [{x:card.x,y:card.y,w:card.width*card.scale,h:card.height*card.scale}] : []),Style.fontScale,"caret")
      x: point.x; y: point.y
    }
  }
}
