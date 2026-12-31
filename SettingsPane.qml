import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "settings" as SettingsUi
import "Config.js" as Config

BorderSurface {
  id: pane
  required property var controller
  readonly property var prefs: controller.preferences
  readonly property var opts: controller.options
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property color muted: Util.mix(color, ink, 0.77)
  readonly property color hairline: Util.alpha(ink, 0.13)
  readonly property bool narrow: width < Style.space(674)
  readonly property bool shortPanel: height < Style.space(530)
  readonly property int pad: Style.space(narrow ? 12 : 20)
  readonly property int rowHeight: Style.space(shortPanel ? 34 : 35)
  readonly property var labels: controller.codes.length > 1 ? controller.codes : ["EN", "RU"]
  property int tab: 0
  property string tentativeStyle: ""
  property string confirmation: ""
  signal closeRequested()
  color: Commons.Color.popups.background
  radius: Style.cornerRadius
  borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, 1)
  LayoutMirroring.enabled: false
  LayoutMirroring.childrenInherit: true
  Local.PluginStrings {
    id: strings
    preference: pane.opts.settingsLanguage
    system: pane.controller.translations.system
  }
  function t(key) {
    if (key === "capsLock") return "Caps Lock"
    if (key === "numLock") return "Num Lock"
    return strings.t(key)
  }
  function label(key, value) {
    if (key === "more") return t("panel." + value)
    if (key === "monitor") return value || t("auto")
    if (key === "uiLanguage") return value === "system" ? t("systemLanguage") : value === "ru" ? "Русский" : "English"
    if (!value) return t("panel.custom")
    if (value === "inherit" || value === "hide") return t(value === "inherit" ? "auto" : "hide")
    return strings.t("choice." + value, value[0].toUpperCase() + value.slice(1))
  }
  function set(key, value) {
    if (key === "preset") prefs.apply(Object.assign({}, prefs.values, Config.presets[value]), false)
    else if (!prefs.update(key, value)) return
    if (["style", "preset", "showIcon", "showLabel", "showAllLayouts", "uiLanguage"].includes(key)) preview.reset()
    if (key === "motion") preview.play("layout")
    if (key === "monitor") controller.preview()
  }
  function choose(anchor, key) { picker.show(anchor, key) }
  function action(key) {
    if (key === "open") {
      prefs.flush()
      Quickshell.execDetached(["omarchy-launch-editor", prefs.path])
      controller.settingsOpen = false
    } else if (key === "export") prefs.exportConfig()
    else {
      confirmation = key
      dialog.selectedIndex = 0
      dialog.forceActiveFocus()
    }
  }
  function dismiss() {
    if (picker.visible) picker.close()
    else if (confirmation) dialog.canceled()
    else closeRequested()
  }
  function follow(item) {
    if (!item.activeFocus || !item.parent) return
    reveal(item)
  }
  function reveal(item) {
    const top = item.mapToItem(scroll.contentItem, 0, 0).y
    if (top < scroll.contentY) scroll.contentY = Math.max(0, top)
    else if (top + item.height > scroll.contentY + scroll.height)
      scroll.contentY = Math.min(top, top + item.height - scroll.height)
  }
  function testLock(kind) { preview.play(kind, true) }
  function demo() { preview.play(preview.kind, true) }
  onTabChanged: {
    scroll.contentY = 0
    preview.reset()
    transition.restart()
  }
  Keys.onPressed: event => {
    if (confirmation) { dialog.handleKey(event); event.accepted = true; return }
    if (event.key === Qt.Key_Escape) dismiss()
    else if (event.modifiers & Qt.ControlModifier) {
      if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) sidebar.go(event.key - Qt.Key_1)
      else if (event.key === Qt.Key_P) demo()
      else return
    } else return
    event.accepted = true
  }

  MouseArea { anchors.fill: parent }
  Item {
    anchors.fill: parent
    anchors.margins: Math.max(1, pane.borderTop)
    enabled: !pane.confirmation
    SettingsUi.Header {
      id: header
      panel: pane
      width: parent.width
      height: Style.space(pane.shortPanel ? 52 : 64)
    }
    Rectangle { width: parent.width; height: 1; y: header.height; color: pane.hairline }
    SettingsUi.Sidebar {
      id: sidebar
      z: 1
      panel: pane
      anchors.top: header.bottom
      anchors.bottom: parent.bottom
      width: Style.space(pane.narrow ? 59 : 186)
    }
    Item {
      anchors.top: header.bottom
      anchors.left: sidebar.right
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.margins: pane.pad
      anchors.topMargin: Style.space(pane.shortPanel ? 8 : 16)
      anchors.bottomMargin: Style.space(9)
      SettingsUi.Preview {
        id: preview
        panel: pane
        width: parent.width
        visible: pane.tab !== 1
        height: visible ? Style.space(pane.shortPanel ? 90 : pane.tab === 3 ? 150 : 116) : 0
      }
      Loader {
        id: monitor
        width: parent.width
        active: pane.tab === 1
        height: active ? Style.space(pane.shortPanel ? 152 : 210) : 0
        sourceComponent: SettingsUi.MonitorPicker { panel: pane }
      }
      Flickable {
        id: scroll
        y: preview.height + monitor.height + Style.space(4)
        height: Math.max(1, parent.height - y)
        width: parent.width + Style.space(10)
        contentWidth: width
        contentHeight: form.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }
        SettingsUi.Pages {
          id: form
          width: scroll.width - Style.space(10)
          panel: pane
          NumberAnimation {
            id: transition
            target: form; property: "opacity"; from: 0.4; to: 1
            duration: Style.duration(140); easing.type: Easing.OutCubic
          }
        }
      }
    }
  }
  SettingsUi.Picker { id: picker; panel: pane }
  ConfirmDialog {
    id: dialog
    anchors.fill: parent
    opened: !!pane.confirmation
    message: pane.t("panel." + pane.confirmation + "Prompt")
    confirmText: pane.t(pane.confirmation)
    cancelText: pane.t("panel.cancel")
    background: pane.color
    foreground: pane.ink
    Keys.onPressed: event => {
      if (event.key === Qt.Key_Space) {
        if (selectedIndex) confirmed()
        else canceled()
      } else handleKey(event)
      event.accepted = true
    }
    onCanceled: { pane.confirmation = ""; header.focusMenu() }
    onConfirmed: {
      if (pane.confirmation === "reset") pane.prefs.apply({}, true)
      else pane.prefs.importConfig()
      canceled()
    }
  }
}
