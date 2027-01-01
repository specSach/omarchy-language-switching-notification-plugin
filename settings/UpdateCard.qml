import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../Releases.js" as Releases

Column {
  id: card
  required property var panel
  readonly property var manager: panel.updates
  readonly property bool available: manager.available
  readonly property bool installed: !!manager.installed
  readonly property string title: installed ? "restartHint" : manager.busy ? manager.operation
    : available ? "updateReady" : manager.problem ? "updates" : manager.checked ? "upToDate" : "skipped"
  readonly property int pad: Style.space(14)
  spacing: Style.space(6)
  Rectangle {
    width: parent.width
    height: contents.implicitHeight + 2*card.pad
    color: Util.mix(card.panel.color,card.panel.accent,0.075)
    border.color: Util.alpha(card.panel.accent,0.3)
    radius: Style.cornerRadius
    Column {
      id: contents
      x: card.pad; y: x; width: parent.width-2*x
      spacing: Style.space(7)
      Label {
        width: parent.width
        text: "Language OSD_nt   v"+Releases.current+((card.available || card.installed) ? "  →  v"+(card.manager.installed || card.manager.latest) : "")
        font.bold: true
        font.pixelSize: Style.font.title
      }
      Label {
        width: parent.width
        text: card.panel.t(card.title)
        color: card.panel.accent
        wrapMode: Text.Wrap
        font.pixelSize: Style.font.body
      }
      Rectangle {
        width: parent.width; height: Style.space(3)
        visible: card.manager.busy
        clip: true
        color: card.panel.hairline
        Rectangle {
          width: parent.width * 0.36; height: parent.height
          color: card.panel.accent
          NumberAnimation on x {
            running: card.manager.busy && !Style.reduceMotion && card.visible
            from: -contents.width * 0.36; to: contents.width
            duration: Style.duration(850); loops: Animation.Infinite
          }
        }
      }
      Label {
        width: parent.width; visible: !!card.manager.problem
        wrapMode: Text.Wrap
        text: visible ? card.panel.t(card.manager.problem) : ""
        color: Commons.Color.warning; font.pixelSize: Style.font.body
      }
      Label {
        width: parent.width; visible: card.manager.checked > 0 && !card.installed
        text: card.panel.t("lastCheck")+": "+Qt.locale(card.panel.opts.settingsLanguage === "ru" ? "ru_RU" : "en_US").toString(new Date(card.manager.checked),"d MMM yyyy  HH:mm")
        color: card.panel.muted; font.pixelSize: Style.font.bodySmall
      }
      Flow {
        width: parent.width
        spacing: Style.space(4)
        Action {
          visible: card.available || card.installed
          width: Math.min(parent.width,implicitWidth)
          enabled: !card.manager.busy && !card.panel.prefs.saving && (card.installed || !card.panel.prefs.invalidFile)
          selected: true
          objectName: "installRelease"
          icon: card.installed ? "󰜉" : "󰇚"
          text: card.panel.t(card.installed ? "restart" : "install")
          textSize: Style.font.body
          onClicked: if (card.installed) card.manager.restart(); else card.manager.start(true)
          onActiveFocusChanged: card.panel.follow(this)
        }
        Action {
          visible: card.available
          icon: "󰏌"; text: card.panel.t("details")
          textSize: Style.font.body
          onClicked: Qt.openUrlExternally(Releases.repo+"/releases/tag/v"+card.manager.latest)
          onActiveFocusChanged: card.panel.follow(this)
        }
        Action {
          visible: !card.installed
          objectName: "updates"
          enabled: !card.manager.busy
          selected: !card.available
          icon: "󰑓"
          text: card.available ? "" : card.panel.t("checkNow")
          tip: card.panel.t("checkAgain")
          textSize: Style.font.body
          onClicked: card.manager.start(false)
          onActiveFocusChanged: card.panel.follow(this)
        }
      }
    }
  }
  Action {
    objectName: "autoCheck"
    property string option:"autoCheck"
    width: parent.width; height: Math.max(card.panel.rowHeight,caption.implicitHeight+Style.space(8))
    Accessible.role: Accessible.CheckBox
    Accessible.name: caption.text; Accessible.checked: toggle.checked
    onClicked: card.panel.set("autoCheck",!toggle.checked)
    onResetRequested: card.panel.context("autoCheck")
    onActiveFocusChanged: card.panel.follow(this)
    Info { panel:card.panel; option:"autoCheck"; anchors.verticalCenter:parent.verticalCenter }
    Label {
      id: caption; x: Style.space(33); width: parent.width-x-Style.space(64)
      anchors.verticalCenter: parent.verticalCenter
      text: card.panel.t("autoCheck")+(card.panel.opts.helpLevel === "fullHelp" ? "\n"+card.panel.describe("autoCheck") : ""); wrapMode: Text.Wrap
    }
    Ui.ToggleSwitch {
      id: toggle; anchors.right: parent.right; anchors.rightMargin: Style.space(9)
      anchors.verticalCenter: parent.verticalCenter; interactive: false
      checked: card.panel.opts.autoCheck; trackHeight: Style.space(19)
      foreground: card.panel.accent
    }
  }
}
