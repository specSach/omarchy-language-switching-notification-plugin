import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import "." as Local
import "Config.js" as Config

PanelWindow {
  id: panel
  required property var controller
  required property bool requested
  readonly property var options: Config.resolve(controller.preferences.values, screen?.name || "")
  readonly property string mode: controller.previewing ? options.style : Config.profile(options, controller.app, controller.fullscreen)
  readonly property bool opened: requested && mode !== "hide"
  readonly property string position: options.position
  readonly property bool topEdge: position.startsWith("top")
  readonly property bool bottomEdge: position.startsWith("bottom")
  readonly property bool leftEdge: position.endsWith("left")
  readonly property bool rightEdge: position.endsWith("right")
  readonly property int travel: Style.space(10)
  readonly property var dock: controller.dock
  // Follow Omarchy's icon, inset and gap metrics, including text scaling.
  readonly property int shelf: options.avoidOverlaps && dock.visibility && dock.visibility !== "off"
    ? Math.round(36 * Style.fontScale) + 2 * Style.spacing.md + Style.spacing.xs : 0
  readonly property int extra: {
    if (!options.avoidOverlaps || !screen) return 0
    const levels = controller.overlayLayers[screen.name]?.levels
    if (!levels) return 0
    return Config.clearance([...(levels["2"] || []), ...(levels["3"] || [])],
      screen, position, screen.width, screen.height)
  }
  readonly property int gapX: Style.space(options.marginX) + (dock.position === (leftEdge ? "left" : "right") ? shelf : 0)
  readonly property int gapY: Style.space(options.marginY) + Math.max(extra, dock.position === (topEdge ? "top" : "bottom") ? shelf : 0)
  property real progress: 0
  function animate() {
    motion.stop()
    const enter = controller.lockKind ? Math.min(160, options.animationIn) : options.animationIn
    const duration = options.animationsEnabled && !Style.reduceMotion ? Style.duration(opened ? enter : options.animationOut) : 0
    if (!duration) { progress = opened ? 1 : 0; return }
    motion.duration = duration
    motion.to = opened ? 1 : 0
    motion.start()
  }
  property bool ready: false
  Component.onCompleted: { ready = true; if (opened) animate() }
  onOpenedChanged: if (ready) animate()
  NumberAnimation { id: motion; target: panel; property: "progress"; easing.type: Easing.OutCubic }
  visible: opened || progress > 0
  color: "transparent"
  WlrLayershell.namespace: "omarchy-osd"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}
  exclusionMode: ExclusionMode.Normal
  exclusiveZone: 0
  anchors { right: panel.rightEdge; left: panel.leftEdge; bottom: panel.bottomEdge; top: panel.topEdge }
  margins {
    right: panel.rightEdge ? panel.gapX : 0
    left: panel.leftEdge ? panel.gapX : 0
    bottom: panel.bottomEdge ? Math.max(0, panel.gapY - panel.travel) : 0
    top: panel.topEdge ? Math.max(0, panel.gapY - panel.travel) : 0
  }
  // The card morphs inside a stable, click-through layer. No Wayland resize
  // round trip per animation frame and no clipping when the pill stretches.
  implicitWidth: Math.max(1, Math.min(Style.space(560), (screen?.width || 800) - 2 * gapX))
  implicitHeight: Math.min(Style.space(250), screen?.height || 260)
  Local.LayoutIndicator {
    id: card
    readonly property var host: panel.controller
    options: panel.options
    mode: panel.mode
    labels: host.codes
    selection: host.selection
    translations: host.translations
    languageNames: host.languageNames
    expanded: host.expanded
    streak: host.streak
    rows: host.rows
    caps: rows.includes("caps") ? !!host.lockCard?.device.capsLock : host.caps
    num: rows.includes("num") ? !!host.lockCard?.device.numLock : host.num
    animate: panel.opened && panel.progress > 0
    sequence: host.sequence
    dwell: host.duration
    opacity: panel.progress
    transformOrigin: panel.rightEdge ? Item.Right : panel.leftEdge ? Item.Left : Item.Center
    scale: (panel.options.motion === "fade" ? 1 : 0.97 + 0.03 * panel.progress) * Math.min(1, parent.width / Math.max(1,width))
    x: panel.leftEdge ? 0 : panel.rightEdge ? parent.width - width : Math.round((parent.width - width) / 2)
    y: {
      const gap = Math.min(panel.gapY, panel.travel)
      const dy = panel.options.motion === "fade" ? 0 : gap * (1 - panel.progress)
      return panel.topEdge ? gap - dy : panel.bottomEdge ? parent.height - height - gap + dy : Math.round((parent.height - height) / 2) + dy
    }
  }
}
