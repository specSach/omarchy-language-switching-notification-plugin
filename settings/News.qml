import QtQuick
import qs.Commons
import "../Releases.js" as Releases

Column {
  id: page
  required property var panel
  property int expanded: 0
  readonly property bool russian: panel.opts.settingsLanguage === "ru"
  readonly property int pad: Style.space(14)
  spacing: Style.space(7)
  Repeater {
    id: entries
    model: Releases.releases
    Rectangle {
      id: entry
      required property int index
      required property var modelData
      readonly property bool open: page.expanded === index
      width: page.width
      height: header.height + details.height
      radius: Style.cornerRadius
      color: Util.mix(page.panel.color,page.panel.accent,open ? 0.075 : 0.035)
      border.color: open ? Util.alpha(page.panel.accent,0.36) : page.panel.hairline
      Behavior on color { ColorAnimation { duration:Style.duration(140) } }
      Action {
        id: header
        objectName: "release."+entry.modelData.version
        width: parent.width; height: Style.space(48)
        alignLeft: true
        icon: entry.open ? "󰅀" : "󰅂"
        text: "v"+entry.modelData.version
        ink: entry.open ? page.panel.accent : page.panel.ink
        Accessible.expanded: entry.open
        onClicked: page.expanded = entry.open ? -1 : entry.index
        onActiveFocusChanged: page.panel.follow(this)
        Rectangle {
          visible: entry.index === 0 && header.width >= Style.space(345)
          x: Style.space(116)
          anchors.verticalCenter: parent.verticalCenter
          color: Util.alpha(page.panel.accent,0.16)
          radius: Math.min(Style.cornerRadius,Style.space(6))
          width: badge.implicitWidth + Style.space(16)
          height: Style.space(22)
          Label {
            id: badge; anchors.centerIn: parent
            text: page.panel.t("current"); color: page.panel.accent
            font.pixelSize: Style.font.bodySmall; font.bold: true
          }
        }
        Label {
          anchors.right: parent.right; anchors.rightMargin: page.pad
          height: parent.height
          color: page.panel.muted
          font.pixelSize: Style.font.body
          text: Qt.locale(page.russian ? "ru_RU" : "en_US").toString(
            new Date(entry.modelData.date+"T12:00:00"),"d MMM yyyy")
        }
      }
      Item {
        id: details
        width: parent.width
        y: header.height
        enabled: entry.open
        visible: height > 0
        clip: true
        height: entry.open ? body.implicitHeight + page.pad : 0
        Behavior on height {
          NumberAnimation { duration: Style.duration(170); easing.type: Easing.OutCubic }
        }
        Column {
          id: body
          x: page.pad; width: parent.width-2*x
          spacing: Style.space(8)
          Repeater {
            model: entry.modelData.notes
            Column {
              required property int index
              required property var modelData
              width: parent.width
              spacing: Style.space(4)
              Label {
                visible: !parent.index || entry.modelData.notes[parent.index-1][0] !== parent.modelData[0]
                text: ({added:"󰐕",improved:"󰏫",fixed:"󰄬"})[parent.modelData[0]]+"  "+page.panel.t(parent.modelData[0])
                color: page.panel.accent; font.bold: true; font.pixelSize: Style.font.body
              }
              Label {
                x: Style.space(24); width: parent.width-x
                text: parent.modelData[page.russian ? 1 : 2]
                wrapMode: Text.Wrap
                lineHeight: 1.18
                font.pixelSize: Style.font.body
              }
            }
          }
          Action {
            width: parent.width; alignLeft: true
            icon: "󰊤"; text: page.panel.t("release")
            textSize: Style.font.body; ink: page.panel.muted
            onActiveFocusChanged: page.panel.follow(this)
            onClicked: Qt.openUrlExternally(Releases.repo+"/releases/tag/v"+entry.modelData.version)
          }
        }
      }
    }
  }
  // When the previous entry folds above the selection, keep the new title in view.
  onExpandedChanged: if (expanded >= 0) settle.restart()
  Timer {
    id: settle; interval: Style.duration(185)
    onTriggered: if (page.expanded >= 0) page.panel.reveal(entries.itemAt(page.expanded))
  }
}
