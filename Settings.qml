import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "settings" as Editor

Item {
  id: root
  required property var controller
  PanelWindow {
    id: win
    visible: !pane.placing
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "omarchy-keyboard-panel"
    Rectangle {
      anchors.fill: parent
      color: Util.alpha(Commons.Color.background, 0.47)
      MouseArea { anchors.fill: parent; onClicked: pane.dismiss() }
      Local.SettingsPane {
        id: pane
        anchors.centerIn: parent
        width: Math.min(parent.width - Style.space(24), preferredWidth)
        height: Math.min(parent.height - Style.space(36), preferredHeight)
        Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
        controller: root.controller
        focus: true
        onCloseRequested: { pane.saveRoute(); fadeOut.start() }
        NumberAnimation on opacity {
          from: 0; to: 1; duration: Style.duration(180); easing.type: Easing.OutCubic
        }
        NumberAnimation {
          id: fadeOut
          target: pane; property: "opacity"; to: 0
          duration: Style.duration(120); easing.type: Easing.OutCubic
          onFinished: root.controller.settingsOpen = false
        }
      }
    }
  }
  Loader {
    active: pane.placing
    sourceComponent: PanelWindow {
      id: desktop
      screen: Quickshell.screens.find(s => s.name === (pane.scope === "screens" ? pane.subject : root.controller.target)) || win.screen
      anchors { left: true; right: true; top: true; bottom: true }
      exclusionMode: pane.opts.respectBar ? ExclusionMode.Normal : ExclusionMode.Ignore
      exclusiveZone: 0
      color: "transparent"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "language-nt-placement"
      Editor.DragSurface {
        anchors.fill: parent
        focus: true
        desktopMode: true
        panel: pane
      }
    }
  }
}
