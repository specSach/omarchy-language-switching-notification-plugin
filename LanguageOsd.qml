import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "." as Local

PanelWindow {
  id: panel
  required property bool opened
  required property var options
  required property var dock
  required property var labels
  required property int selection
  required property string caption
  readonly property bool topEdge: options.position.startsWith("top")
  readonly property bool leftEdge: options.position.endsWith("left")
  readonly property int travel: Style.space(10)
  readonly property int gap: Style.space(options.margin)
  readonly property int clearance: dock.visibility && dock.visibility !== "off" ? Style.space(56) : 0
  readonly property int horizontalGap: gap + (dock.position === (leftEdge ? "left" : "right") ? clearance : 0)
  readonly property int verticalGap: gap + (dock.position === (topEdge ? "top" : "bottom") ? clearance : 0)
  property real progress: opened ? 1 : 0
  Behavior on progress {
    NumberAnimation {
      duration: panel.options.animationsEnabled ? Style.duration(panel.opened ? panel.options.animationIn : panel.options.animationOut) : 0
      easing.type: Easing.OutCubic
    }
  }
  visible: opened || progress > 0
  color: "transparent"
  WlrLayershell.namespace: "omarchy-osd"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}
  exclusionMode: ExclusionMode.Normal
  exclusiveZone: 0
  anchors {
    right: !panel.leftEdge
    left: panel.leftEdge
    bottom: !panel.topEdge
    top: panel.topEdge
  }
  margins {
    right: panel.leftEdge ? 0 : panel.horizontalGap
    left: panel.leftEdge ? panel.horizontalGap : 0
    bottom: panel.topEdge ? 0 : Math.max(0, panel.verticalGap - panel.travel)
    top: panel.topEdge ? Math.max(0, panel.verticalGap - panel.travel) : 0
  }
  implicitWidth: card.implicitWidth
  implicitHeight: card.implicitHeight + Math.min(verticalGap, travel)
  Local.LayoutIndicator {
    id: card
    options: panel.options
    labels: panel.labels
    selection: panel.selection
    caption: panel.caption
    animateSwitch: panel.labels.length > 1
    opacity: panel.progress
    scale: 0.97 + 0.03 * panel.progress
    y: Math.min(panel.verticalGap, panel.travel) * (panel.topEdge ? panel.progress : 1 - panel.progress)
  }
}
