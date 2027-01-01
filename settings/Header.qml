import QtQuick
import qs.Commons
import "../Config.js" as Config

Item {
  id: header
  required property var panel
  function focusMenu() { more.forceActiveFocus() }
  function focusMode() { (panel.basic ? simple : advanced).forceActiveFocus() }
  readonly property bool compact: width < Style.space(570)
  Label {
    id: logo
    visible: actions.x > x + Style.space(40)
    x: header.panel.pad
    height: parent.height
    text: "󰌌"
    color: header.panel.accent
    font.pixelSize: Style.space(24)
  }
  Label {
    anchors.left: logo.right
    anchors.leftMargin: Style.space(12)
    anchors.right: actions.left
    anchors.rightMargin: Style.space(8)
    visible: width > Style.space(65)
    height: parent.height
    font.pixelSize: Style.font.heading
    font.bold: true
    text: width < Style.space(150) ? "OSD_nt" : "Language OSD_nt"
  }
  Row {
    id: actions
    anchors.right: parent.right
    anchors.rightMargin: Style.space(12)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(header.compact ? 2 : 5)
    Rectangle {
      width: modes.width + Style.space(4)
      height: Style.space(36)
      radius: Math.min(Style.cornerRadius,Style.space(9))
      color: Util.alpha(header.panel.ink,0.06)
      Row {
        id: modes
        anchors.centerIn: parent
        ModeButton { id: simple; simpleMode: true }
        ModeButton { id: advanced; simpleMode: false }
      }
    }
    Repeater {
      model: ["undo","redo"]
      Action {
        required property int index
        required property string modelData
        visible: header.width > Style.space(index ? 755 : 595)
        enabled: !header.panel.draft && !!(index ? header.panel.prefs.future : header.panel.prefs.past).length
        icon: index ? "󰑎" : "󰕌"
        tip: header.panel.t(modelData) + (index ? "  Ctrl+Shift+Z" : "  Ctrl+Z")
        width: height
        onClicked: header.panel.prefs.history(index === 1)
      }
    }
    Rectangle {
      id: languages
      visible: header.width >= Style.space(725)
      property string option:"settingsLanguage"
      readonly property int current: Config.choices.settingsLanguage.indexOf(header.panel.opts.settingsLanguage)
      readonly property int cell: Style.space(38)
      readonly property int inset: Style.space(3)
      width: 2 * (cell + inset)
      height: Style.space(36)
      radius: Style.cornerRadius
      color: Util.alpha(header.panel.ink, 0.065)
      function choose(index) {
        if (current !== index) header.panel.set("settingsLanguage", Config.choices.settingsLanguage[index])
        buttons.itemAt(index).forceActiveFocus()
      }
      Rectangle {
        x: languages.inset + languages.current * width
        y: languages.inset
        width: languages.cell
        height: parent.height - 2 * y
        radius: Math.max(0, parent.radius - y)
        color: Util.alpha(header.panel.accent, 0.23)
        Behavior on x { NumberAnimation { duration: Style.duration(145); easing.type: Easing.OutCubic } }
      }
      Repeater {
        id: buttons
        model: Config.choices.settingsLanguage
        Action {
          required property string modelData
          required property int index
          x: languages.inset + width * index
          y: languages.inset
          width: languages.cell
          height: languages.height - 2 * y
          radius: Math.max(0, languages.radius - y)
          textSize: Style.font.body
          readonly property bool chosen: index === languages.current
          ink: chosen ? header.panel.accent : header.panel.muted
          text: modelData.toUpperCase()
          tip: modelData === "ru" ? "Настройки на русском" : "Settings in English"
          activeFocusOnTab: chosen || activeFocus
          Accessible.role: Accessible.RadioButton
          Accessible.name: tip
          Accessible.checked: chosen
          onClicked: languages.choose(index)
          Keys.onLeftPressed: languages.choose(0)
          Keys.onRightPressed: languages.choose(1)
        }
      }
    }
    Action {
      icon: "󰛐"
      visible: header.width >= Style.space(460)
      text: header.width < Style.space(880) ? "" : header.panel.t("preview")
      tip: header.panel.t("preview") + "  Ctrl+P"
      onClicked: header.panel.demo()
    }
    Action {
      objectName: "searchButton"
      visible: header.width > Style.space(375)
      width: height
      icon: "󰍉"
      tip: header.panel.t("search") + "  Ctrl+F"
      onClicked: header.panel.search()
    }
    Action {
      id: more
      objectName: "more"
      width: height
      icon: "󰇘"
      tip: header.panel.t("panel.more")
      onClicked: header.panel.choose(more, "more")
      Rectangle {
        anchors.right: parent.right; anchors.top: parent.top
        anchors.margins: Style.space(3)
        width: Style.space(6); height: width; radius: width/2
        color: header.panel.accent
        visible: header.panel.updates.unread || header.panel.updates.available
      }
    }
    Action {
      width: height
      icon: "󰅖"
      tip: header.panel.t("panel.close") + "  Esc"
      onClicked: header.panel.closeRequested()
    }
  }
  component ModeButton: Action {
    required property bool simpleMode
    readonly property string option: "settingsMode"
    objectName: simpleMode ? "basicMode" : "advancedMode"
    height: Style.space(32)
    width: Math.min(implicitWidth,Math.max(Style.space(70),(header.width-Style.space(105))/2))
    radius: Math.min(Style.cornerRadius,Style.space(7))
    text: header.panel.t(objectName)
    textSize: header.compact ? Style.font.bodySmall : Style.font.body
    selected: simpleMode === header.panel.basic
    enabled: !header.panel.draft
    activeFocusOnTab: selected || activeFocus
    tip: header.panel.t(simpleMode ? "basicHint" : "advancedHint")
    Accessible.role: Accessible.RadioButton
    Accessible.checked: selected
    Accessible.description: tip
    onClicked: header.panel.switchMode(simpleMode)
    Keys.onLeftPressed: { header.panel.switchMode(true); header.focusMode() }
    Keys.onRightPressed: { header.panel.switchMode(false); header.focusMode() }
  }
}
