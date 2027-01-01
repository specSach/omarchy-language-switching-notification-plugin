import QtQuick
import qs.Commons
import qs.Commons as Commons

Action {
  id: status
  required property var panel
  readonly property var prefs: panel.prefs
  readonly property string message: prefs.problem ? panel.t("error")
    : prefs.saving ? panel.t("panel.saving")
    : hide.running && prefs.notice ? panel.t("panel." + prefs.notice) : panel.t("panel.saved")
  readonly property string description: prefs.problem || (prefs.notice ? panel.t(prefs.notice) : panel.t("autosave"))
  alignLeft: panel.basic || !panel.narrow
  textSize: Style.font.bodySmall
  text: alignLeft ? message : ""
  icon: prefs.problem ? "󰗖" : prefs.saving ? "󰠘" : "󰗡"
  ink: prefs.problem ? Commons.Color.warning : panel.muted
  tip: details.visible ? "" : description
  Accessible.name: message
  Accessible.description: description
  onClicked: details.visible = !details.visible
  onActiveFocusChanged: if (!activeFocus) details.visible = false
  Rectangle {
    id: details
    visible: false
    width: Math.min(status.panel.width - Style.space(40), Style.space(340))
    height: info.implicitHeight + Style.space(24)
    anchors.bottom: parent.top
    color: status.panel.color
    border.color: status.panel.accent
    radius: Style.cornerRadius
    Label {
      id: info
      width: parent.width - Style.space(24)
      anchors.centerIn: parent
      wrapMode: Text.Wrap
      maximumLineCount: 6
      text: status.description
    }
  }
  Connections {
    target: status.prefs
    function onNoticeChanged() { details.visible = false; hide.restart() }
    function onProblemChanged() { details.visible = !!status.prefs.problem; hide.restart() }
  }
  Timer { id: hide; interval: 3800; onTriggered: details.visible = false }
}
