import QtQuick
import qs.Commons
import ".." as Plugin
import "../Config.js" as Config

Item {
  id: root
  required property var panel
  readonly property int current: Config.positions.indexOf(panel.opts.position)
  readonly property int column: current % 3
  readonly property int row: Math.floor(current / 3)
  readonly property bool caret: panel.opts.placement === "caret"
  readonly property bool anchored: caret && ["pointer","hide"].includes(panel.opts.caretFallback)
  readonly property bool dragging: panel.opts.placement === "free" || panel.section === "zones"
    || (caret && panel.opts.caretFallback === "free")
  function move(dx, dy) {
    const col = Math.min(2, Math.max(0, column + dx))
    const line = Math.min(2, Math.max(0, row + dy))
    if (line * 3 + col !== current) panel.set("position", Config.positions[line * 3 + col])
    cells.itemAt(current).forceActiveFocus()
  }
  Rectangle {
    id: screen
    anchors.horizontalCenter: parent.horizontalCenter
    height: parent.height - Style.space(36)
    width: Math.min(root.width, Math.round(height * 16 / 9))
    color: Util.mix(root.panel.color, root.panel.accent, 0.075)
    radius: Style.cornerRadius
    border.color: Util.alpha(root.panel.ink, 0.48)
    border.width: Style.space(2)
    Grid {
      visible: !root.dragging && !root.anchored
      anchors.fill: parent
      anchors.margins: Style.space(4)
      columns: 3
      Repeater {
        id: cells
        model: Config.positions
        Action {
          required property string modelData
          required property int index
          width: parent.width / 3
          height: parent.height / 3
          readonly property bool chosen: index === root.current
          objectName: "grid."+modelData
          activeFocusOnTab: chosen || activeFocus
          Accessible.role: Accessible.RadioButton
          Accessible.checked: chosen
          tip: root.panel.t("panel." + modelData)
          onClicked: root.panel.set("position", modelData)
          Keys.onUpPressed: root.move(0, -1)
          Keys.onDownPressed: root.move(0, 1)
          Keys.onLeftPressed: root.move(-1, 0)
          Keys.onRightPressed: root.move(1, 0)
          Rectangle {
            visible: !parent.chosen
            anchors.centerIn: parent
            width: Style.space(7); height: width; radius: width / 2
            color: parent.hovered ? root.panel.accent : Util.alpha(root.panel.ink, 0.36)
          }
        }
      }
    }
    Rectangle {
      visible: root.anchored && !root.dragging
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height * 0.3
      width: Style.space(2); height: Style.space(19)
      color: root.panel.accent
    }
    Plugin.LayoutIndicator {
      visible: !root.dragging
      options: root.panel.opts
      labels: root.panel.labels
      translations: root.panel.controller.translations
      transformOrigin: Item.TopLeft
      scale: Math.min(0.52, screen.width * 0.3 / width, screen.height * 0.18 / height)
      readonly property real gapX: Style.space(8) + options.marginX * screen.width / 1600
      readonly property real gapY: Style.space(8) + options.marginY * screen.height / 900
      x: root.anchored ? (screen.width-width*scale)/2 : gapX + root.column * (screen.width - width * scale - 2 * gapX) / 2
      y: root.anchored ? screen.height*0.3+Style.space(27) : gapY + root.row * (screen.height - height * scale - 2 * gapY) / 2
      Behavior on x { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
      Behavior on y { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
    }
    Loader {
      active: root.dragging
      anchors.fill: parent
      anchors.margins: Style.space(3)
      sourceComponent: DragSurface { panel: root.panel }
    }
  }
  Rectangle {
    anchors.horizontalCenter: parent.horizontalCenter
    y: screen.height
    width: Style.space(9); height: Style.space(6)
    color: Util.alpha(root.panel.ink, 0.48)
    Rectangle {
      width: Style.space(54); height: Style.space(2)
      anchors.horizontalCenter: parent.horizontalCenter
      y: parent.height
      color: parent.color
    }
  }
  Label {
    anchors.bottom: parent.bottom
    anchors.horizontalCenter: parent.horizontalCenter
    text: root.panel.section === "zones" ? root.panel.t("drawZone") : root.anchored
      ? root.panel.t("fallback")+" · "+root.panel.label("caretFallback",root.panel.opts.caretFallback)
      : root.dragging ? root.panel.t("drag")
      : (root.panel.opts.placement === "grid" ? "" : root.panel.t("fallback")+" · ") + root.panel.t("panel." + root.panel.opts.position)
    color: root.panel.muted
    font.pixelSize: Style.font.body
  }
}
