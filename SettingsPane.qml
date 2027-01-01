import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "settings" as SettingsUi
import "Config.js" as Config
import "settings/Copy.js" as Copy

BorderSurface {
  id: pane
  required property var controller
  readonly property var prefs: controller.preferences
  readonly property var updates: controller.updates
  property string section: ""
  property string scope: ""
  property string subject: ""
  property string layoutCode: labels[0]
  property bool placing: false
  property string highlight: ""
  property bool slow: false
  property var draft: null
  property var base: null
  function stage(data) {
    base = prefs.values
    draft = Object.assign({},data)
    navigate("compare")
  }
  function finish(accept) {
    const changes = draft
    draft = null
    if (accept && (base !== prefs.values || !write(changes))) { draft = changes; prefs.problem = "JSON: conflict"; return }
    navigate("")
  }
  Component.onCompleted: {
    if (controller.initialSection) navigate(controller.initialSection)
    else if (controller.automation && !prefs.introduced && !prefs.diskText) navigate("wizard")
  }
  readonly property var opts: draft && ["compare","wizard"].includes(section) ? Object.assign({},controller.options,draft)
    : !scope ? controller.options : Config.resolve(prefs.values,
    scope === "screens" ? subject : "", scope === "profiles" ? subject : "", controller.theme || "",
    scope === "workspaces" ? subject : "", scope === "languages" ? subject : "")
  readonly property bool mapping: tab === 1 && (!section || section === "zones")
  readonly property bool showSample: !mapping && ["","palette","layouts","profile","tuning","presets","designer","mini","wizard"].includes(section)
  readonly property var applicationNames: controller.applications || []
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
    return Copy.get(key,strings.language) || strings.t(key,strings.t("panel."+key))
  }
  function label(key, value) {
    if (key === "more") return Copy.get(value,strings.language) || t("panel." + value)
    if (key === "monitor") return value || t("auto")
    if (key === "preset" && Config.has(opts.userPresets,value)) return value
    if (key === "uiLanguage") return value === "system" ? t("systemLanguage") : value === "ru" ? "Русский" : "English"
    if (!value) return t("panel.custom")
    if (value === "inherit" || value === "hide") return t(value === "inherit" ? "auto" : "hide")
    if (key === "position") return t("panel."+value)
    if (value === "auto") return t("auto")
    return strings.t("choice." + value, Copy.get(value,strings.language) || value[0].toUpperCase() + value.slice(1))
  }
  function navigate(next, group, id) {
    if (["compare","wizard"].includes(next)) {
      if (!draft) { base = prefs.values; draft = {} }
    } else draft = null
    if (section === "wizard" && next !== "wizard") prefs.welcomeDone()
    highlight = ""
    scope = group || ""
    subject = id || ""
    section = next
    if (next === "news") updates.markRead()
    preview.reset(!!next)
    scroll.contentY = 0
    pane.forceActiveFocus()
    transition.restart()
  }
  function back() {
    if (scope) navigate(scope === "profiles" ? "apps" : scope)
    else navigate(section === "zones" ? "avoidance" : "")
  }
  function mapValue(map, key, value) {
    if (!key || key in Object.prototype) return false
    const updated = Object.assign({},prefs.values[map] || {})
    if (value === undefined) delete updated[key]
    else updated[key] = value
    return prefs.update(map,updated)
  }
  function write(changes) {
    if (!changes) return false
    if (draft && ["compare","wizard"].includes(section)) {
      const patch = Object.assign({},draft,changes)
      for (const k of Object.keys(patch)) if (patch[k] === undefined) delete patch[k]
      draft = patch
      return true
    }
    const name = controller.theme || ""
    const rule = scope === "profiles" ? Config.rule(prefs.values,subject) : prefs.values[scope]?.[subject]
    const next = Object.assign({},scope ? rule : prefs.values)
    const bound = !scope && prefs.values.themes?.[name]
    const overrides = Object.assign({},bound || {})
    for (const key of Object.keys(changes)) {
      const target = bound && !Config.globals.includes(key) && !Config.maps.includes(key) ? overrides : next
      if (changes[key] === undefined) delete target[key]
      else target[key] = changes[key]
    }
    if (bound && !("themes" in changes)) next.themes = Object.assign({},next.themes,{[name]:overrides})
    return scope ? mapValue(scope,subject,Object.keys(next).length ? next : undefined) : prefs.apply(next,false)
  }
  function savePosition(x,y) {
    if (opts.placement === "caret" && opts.caretFallback === "free") write({freeX:x,freeY:y})
    else write({placement:"free",freeX:x,freeY:y})
  }
  function resetOption(key) { if (key !== "preset") write({[key]:undefined}) }
  function set(key, value) {
    if (key === "preset") write(Config.presetData(opts,value))
    else if (key === "style" && opts.designer) write({style:value,designer:false})
    else if (Config.globals.includes(key) && !draft) prefs.update(key,value)
    else if (!write({[key]:value})) return
    if (["style", "preset", "showIcon", "showLabel", "showAllLayouts", "uiLanguage"].includes(key)) preview.reset()
    if (key === "motion") preview.play("layout")
    if (key === "monitor") controller.preview()
  }
  function choose(anchor, key) { picker.show(anchor, key) }
  function action(key) {
    if (key === "about" || key === "news") navigate(key)
    else if (key === "undo" || key === "redo") prefs.history(key === "redo")
    else if (key === "open") {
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
    else if (section) back()
    else closeRequested()
  }
  function search() { finder.open() }
  function favorite(hit) {
    const keys = opts.favorites
    prefs.update("favorites",keys.includes(hit.key) ? keys.filter(k => k !== hit.key) : keys.concat(hit.key))
  }
  readonly property var starred: section === "favorites" ? finder.results("").filter(h => opts.favorites.includes(h.key)) : []
  function locate(key, index, page) {
    tab = index
    navigate(page || "")
    highlight = key
    flash.restart()
    Qt.callLater(focusResult)
  }
  function focusResult() {
    if (!highlight) return
    function find(item, key) {
      if (item.objectName === key) return item
      for (const child of item.children) {
        const hit = find(child,key)
        if (hit) return hit
      }
      return null
    }
    let target = find(form,highlight)
    if (!target || !target.visible) {
      const groups = {freeX:"placement",freeY:"placement",snap:"placement",move:"placement",side:"placement",caretFallback:"placement",
        pointerGap:"placement",followPointer:"placement",marginX:"placement",marginY:"placement",monitor:"activeMonitorOnly",
        showIcon:"style",showLabel:"style",showAllLayouts:"style",cornerSize:"followSystemCorners",
        x1:"easing",x2:"easing",y1:"easing",y2:"easing",batteryThreshold:"keyboardBattery",offSound:"differentOff"}
      target = find(form,groups[highlight] || "customLook")
    }
    if (target && target.visible) { target.forceActiveFocus(); reveal(target) }
  }
  Timer { id: flash; interval: 1700; onTriggered: pane.highlight = "" }
  Timer { id: focusLater; interval: 215; onTriggered: pane.focusResult() }
  onHighlightChanged: if (highlight) focusLater.restart()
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
  function replay() { preview.replay() }
  function demo() {
    if (draft) controller.tryOptions(draft)
    else if (scope) controller.scopedPreview(scope,subject)
    else preview.play(preview.kind, true)
  }
  onTabChanged: navigate("")
  Keys.onPressed: event => {
    if (confirmation) { dialog.handleKey(event); event.accepted = true; return }
    if (event.key === Qt.Key_Escape) dismiss()
    else if (event.modifiers & Qt.ControlModifier) {
      if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) sidebar.go(event.key - Qt.Key_1)
      else if (event.key === Qt.Key_P) demo()
      else if (event.key === Qt.Key_F) search()
      else if (event.key === Qt.Key_Z) prefs.history(!!(event.modifiers & Qt.ShiftModifier))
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
      Item {
        id: trail
        width: parent.width
        visible: !!pane.section
        height: visible ? Style.space(42) : 0
        SettingsUi.Action {
          width: height
          icon: "󰁍"
          tip: pane.t("back")
          onClicked: pane.back()
        }
        SettingsUi.Label {
          x: Style.space(44)
          width: parent.width - x - clear.width
          height: Style.space(36)
          text: pane.scope ? pane.subject : pane.t(pane.section)
          font.pixelSize: Style.font.title
          font.bold: true
        }
        SettingsUi.Action {
          id: clear
          width: visible ? implicitWidth : 0
          visible: !!pane.scope
          anchors.right: parent.right
          text: pane.t("remove")
          ink: Commons.Color.urgent
          onClicked: { pane.mapValue(pane.scope,pane.subject,undefined); pane.back() }
        }
      }
      SettingsUi.Preview {
        id: preview
        y: trail.height
        panel: pane
        width: parent.width
        visible: pane.showSample
        height: visible ? Style.space(pane.shortPanel ? 90 : pane.tab === 3 ? 150 : 116) : 0
      }
      Loader {
        id: monitor
        y: trail.height
        width: parent.width
        active: pane.mapping
        height: active ? Style.space(pane.shortPanel ? 143 : 188) : 0
        sourceComponent: SettingsUi.MonitorPicker { panel: pane }
      }
      Flickable {
        id: scroll
        y: trail.height + preview.height + monitor.height + Style.space(4)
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
  SettingsUi.Search { id: finder; panel: pane }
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
