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
import "settings/Guide.js" as Guide
import "settings/Navigation.js" as Nav

BorderSurface {
  id: pane
  required property var controller
  readonly property var prefs: controller.preferences
  readonly property var updates: controller.updates
  property string section: controller.options.settingsMode === "basicMode" ? "quick" : ""
  property string scope: ""
  property string subject: ""
  property string layoutCode: labels[0]
  property bool placing: false
  property string highlight: ""
  property bool slow: false
  property var draft: null
  property var base: null
  readonly property var defaults: Config.resolve({})
  // Search and direct links may temporarily show an advanced page. Only
  // choosing a mode explicitly changes the preferred view on next open.
  readonly property bool basic: section === "quick" || (trial && origin?.page === "quick")
  readonly property int preferredWidth: Style.space(basic ? 632 : 908)
  readonly property int preferredHeight: Style.space(basic ? 616 : 674)
  property var lastAdvanced: ({tab:0,page:""})
  readonly property string currentPage: section || tabs[tab]
  readonly property string scopePage: scope === "profiles" ? "apps" : scope
  readonly property var category: Nav.groupFor(scopePage || currentPage)
  readonly property bool showTabs: !basic && !!category && category.tabs.some(entry => entry[0] === currentPage)
  readonly property bool trial: section === "trial"
  property string trialKey: ""
  property var origin: null
  property var visits: []
  property int visit: -1
  property bool routing: false
  property bool started: false
  readonly property var tabs: ["appearance","position","motion","indicators","behavior"]
  function openPage(key) {
    const index = tabs.indexOf(key)
    if (index >= 0) go(index,"")
    else navigate(key)
  }
  function switchMode(simple) {
    if (draft) return
    const mode = simple ? "basicMode" : "advancedMode"
    if (!prefs.invalidFile && !prefs.chooseMode(mode)) return
    if (simple) go(0,"quick")
    else if (basic) go(lastAdvanced.tab,lastAdvanced.page)
    else saveRoute()
  }
  function route() { return {tab,page:section,group:scope,id:subject} }
  function go(index,page,group,id) {
    routing = true
    tab = index
    routing = false
    navigate(page || "",group,id)
  }
  function travel(delta) {
    const next = visits[visit+delta]
    if (!next) return
    visit += delta
    routing = true
    tab = next.tab
    navigate(next.page,next.group,next.id)
    routing = false
  }
  function openKey(key) {
    const hit = finder.results("").find(h => h.key === key)
    if (hit) locate(key,hit.tab,hit.page)
  }
  function explain(key) { help.show(key) }
  function context(key) {
    if (opts.rightClick === "contextMenu") explain(key)
    else resetOption(key)
  }
  function describe(key) { return Guide.hint(key,opts.settingsLanguage) }
  function changed(key) {
    if (scope) return Config.has((scope === "profiles" ? Config.rule(prefs.values,subject) : prefs.values[scope]?.[subject]) || {},key)
    return key !== "preset" && JSON.stringify(opts[key]) !== JSON.stringify(defaults[key])
  }
  function format(key,v) {
    if (v === undefined || v === "") return "—"
    if (typeof v === "boolean") return t(v ? "on" : "off")
    if (["favorites","parts","zones"].includes(key) && typeof v === "object")
      return [...v].map(x => typeof x === "string" ? t(x) : JSON.stringify(x)).join(", ") || "—"
    if (key === "settingsLanguage") return v === "ru" ? "Русский" : "English"
    if (typeof v === "object") return String(Object.keys(v).length)
    if (Config.choices[key]) return label(key,String(v))
    return String(v)
  }
  readonly property var contextLayers: [
    ["themes",controller.theme],["screens",controller.activeOutput],["workspaces",controller.automation?.workspace],
    ["profiles",String(controller.activeApp || controller.sensors?.observed?.app || "").toLowerCase()],
    ["languages",controller.codes[controller.index]]]
  function sourceFor(key) {
    for (let i=contextLayers.length-1;i>=0;i--) {
      const [group,id] = contextLayers[i]
      if (!id) continue
      const data = group === "profiles" ? Config.rule(prefs.values,id) : prefs.values[group]?.[id]
      if (data && Config.has(data,key)) return {group,id,value:data[key]}
    }
    return null
  }
  function trialDemo() {
    if (["combineLayout","combineLocks","lockColors","layoutLocks","rowMotion"].includes(trialKey)) {
      preview.play("layout")
      preview.play("caps")
    } else if (["placement","position","side","pointerGap","smartSide","marginX","marginY"].includes(trialKey)) demo()
    else preview.replay()
  }
  function trySetting(key) {
    origin = route()
    trialKey = key
    base = prefs.values
    draft = {}
    navigate("trial",scope,subject)
  }
  function endTrial(accept) {
    const patch = draft
    draft = null
    if (accept && (base !== prefs.values || !write(patch))) { draft = patch; prefs.problem = "JSON: conflict"; return }
    const target = origin
    go(target.tab,target.page,target.group,target.id)
  }
  readonly property var resetKeys: {
    if (scope || draft) return []
    const keys = finder.index.filter(row => row[1] === section && (section || tab === row[0]))
      .reduce((all,row) => all.concat(row[2].split(" ")),[])
    if (section === "cursor") keys.push("placement","side","pointerGap","caretFallback","smartSide")
    if (section === "quick") keys.push(...Nav.essentials)
    if (!section && tab === 4) keys.push("hideOnType")
    if (section === "tuning") keys.push("progress","motion")
    if (section === "zones") keys.push("zones")
    const theme = prefs.values.themes?.[controller.theme]
    return keys.filter(k => k && (!Config.maps.includes(k) || k === "barTints") &&
      Config.has(theme && !Config.globals.includes(k) && !Config.maps.includes(k) ? theme : prefs.values,k))
  }
  function resetSection() {
    const changes = {}
    for (const key of resetKeys) changes[key] = undefined
    if (Object.keys(changes).length) write(changes)
  }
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
    started = true
    const last = prefs.lastPage
    if (opts.rememberPage && last && finder.index.some(row => row[1] === last.page) && !["wizard","compare","quick"].includes(last.page))
      lastAdvanced = last
    if (controller.initialSection) navigate(controller.initialSection)
    else if (opts.settingsMode === "basicMode") navigate("quick")
    else go(lastAdvanced.tab,lastAdvanced.page)
  }
  readonly property var opts: draft ? Object.assign({},resolved,draft) : resolved
  readonly property var resolved: !scope ? controller.options : Config.resolve(prefs.values,
    scope === "screens" ? subject : "", scope === "profiles" ? subject : "", controller.theme || "",
    scope === "workspaces" ? subject : "", scope === "languages" ? subject : "")
  readonly property bool mapping: tab === 1 && (!section || section === "zones")
  readonly property bool showSample: !mapping && ["","quick","trial","palette","layouts","profile","tuning","presets","designer","mini","wizard"].includes(section)
  readonly property var applicationNames: controller.applications || []
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  readonly property color muted: Util.mix(color, ink, 0.77)
  readonly property color hairline: Util.alpha(ink, 0.13)
  readonly property bool narrow: width < Style.space(674)
  readonly property bool shortPanel: height < Style.space(530)
  readonly property int pad: Style.space(narrow ? 12 : 20)
  readonly property int rowHeight: Style.space(opts.density === "comfortable" ? 44 : opts.density === "compact" ? 30 : shortPanel ? 34 : 35)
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
    const entry = next && finder.index.find(row => row[1] === next)
    if (entry && tab !== entry[0]) {
      const previousRouting = routing
      routing = true
      tab = entry[0]
      routing = previousRouting
    }
    if (["compare","wizard"].includes(next)) {
      if (!draft) { base = prefs.values; draft = {} }
    } else if (next !== "trial") draft = null
    if (section === "wizard" && next !== "wizard") prefs.welcomeDone()
    highlight = ""
    scope = group || ""
    subject = id || ""
    section = next
    if (started && !routing && !["trial","compare","wizard","convert"].includes(next)) {
      const current = route()
      if (JSON.stringify(current) !== JSON.stringify(visits[visit])) {
        visits = visits.slice(0,visit+1).concat([current]).slice(-40)
        visit = visits.length-1
      }
    }
    if (started && !basic && !scope && !draft && next !== "convert") {
      lastAdvanced = {tab,page:next}
      if (opts.rememberPage) pageSave.restart()
    }
    if (next === "news") updates.markRead()
    preview.reset(!!next)
    scroll.contentY = 0
    pane.forceActiveFocus()
    transition.restart()
  }
  function back() {
    if (trial) endTrial(false)
    else if (scope) navigate(scopePage)
    else if (parentPage) openPage(parentPage)
    else navigate("")
  }
  readonly property string parentPage: trial ? origin?.page || tabs[origin?.tab] || "" :
    Nav.parents[section] || (category && category.tabs[0][0] !== currentPage ? category.tabs[0][0] :
      opts.settingsMode === "basicMode" && !basic ? "quick" : "")
  function saveRoute() {
    if (started && opts.rememberPage) prefs.savePage(lastAdvanced)
  }
  Timer { id:pageSave; interval:250; onTriggered:pane.saveRoute() }
  function mapValue(map, key, value) {
    if (!key || key in Object.prototype) return false
    const updated = Object.assign({},prefs.values[map] || {})
    if (value === undefined) delete updated[key]
    else updated[key] = value
    return prefs.update(map,updated)
  }
  function write(changes) {
    if (!changes) return false
    if (draft && ["compare","wizard","trial"].includes(section)) {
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
  function resetOption(key) {
    if (key === "preset") return
    if (key === "settingsMode") { switchMode(true); return }
    if (!draft && Config.globals.includes(key)) prefs.update(key,undefined)
    else write({[key]:undefined})
  }
  function set(key, value) {
    if (key === "settingsMode") { switchMode(value === "basicMode"); return }
    if (key === "preset") write(Config.presetData(opts,value))
    else if (key === "style" && opts.designer) write({style:value,designer:false})
    else if (Config.globals.includes(key) && !draft) prefs.update(key,value)
    else if (!write({[key]:value})) return
    if (["style", "preset", "showIcon", "showLabel", "showAllLayouts", "uiLanguage"].includes(key)) preview.reset()
    if (key === "motion") preview.play("layout")
    if (key === "monitor" && !draft) controller.preview()
    if (key === "rememberPage" && !draft) { if (value) saveRoute(); else prefs.savePage(null) }
  }
  function choose(anchor, key) { picker.show(anchor, key) }
  function action(key) {
    if (key === "settingsLanguage") set(key,opts.settingsLanguage === "ru" ? "en" : "ru")
    else if (key === "about" || key === "news") navigate(key)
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
    else if (trial || scope || parentPage || draft) back()
    else closeRequested()
  }
  function search() { finder.open() }
  function favorite(hit) {
    const keys = opts.favorites
    prefs.update("favorites",keys.includes(hit.key) ? keys.filter(k => k !== hit.key) : keys.concat(hit.key))
  }
  readonly property var starred: section === "favorites" ? finder.results("").filter(h => opts.favorites.includes(h.key)) : []
  function locate(key, index, page) {
    if (key === "settingsMode") { header.focusMode(); return }
    if (basic && Nav.essentials.includes(key)) go(0,"quick")
    else go(index,page)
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
  onTabChanged: if (!routing && started) navigate("")
  Keys.onPressed: event => {
    if (confirmation) { dialog.handleKey(event); event.accepted = true; return }
    if (event.key === Qt.Key_Escape) dismiss()
    else if (event.key === Qt.Key_F1) {
      let item = pane.Window.window?.activeFocusItem
      while (item && !item.option) item = item.parent
      if (item?.option) explain(item.option)
      else navigate("interfacePage")
    } else if ((event.modifiers & Qt.AltModifier) && [Qt.Key_Left,Qt.Key_Right].includes(event.key))
      travel(event.key === Qt.Key_Left ? -1 : 1)
    else if (event.modifiers & Qt.ControlModifier) {
      if (event.key >= Qt.Key_1 && event.key <= Qt.Key_5) sidebar.go(event.key - Qt.Key_1)
      else if (event.key === Qt.Key_P) demo()
      else if (event.key === Qt.Key_F) search()
      else if (event.key === Qt.Key_Z && !draft) prefs.history(!!(event.modifiers & Qt.ShiftModifier))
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
      height: Style.space(pane.shortPanel ? 50 : 60)
    }
    Rectangle { width: parent.width; height: 1; y: header.height; color: pane.hairline }
    SettingsUi.Sidebar {
      id: sidebar
      z: 1
      panel: pane
      anchors.top: header.bottom
      anchors.bottom: parent.bottom
      visible: !pane.basic
      width: visible ? Style.space(pane.narrow ? 59 : 195) : 0
    }
    Item {
      id: footer
      z: 2
      visible: pane.section === "quick"
      anchors.bottom: parent.bottom
      width: parent.width
      height: visible ? Style.space(46) : 0
      Rectangle {
        x: pane.pad; width: parent.width-2*x; height: 1
        color: pane.hairline
      }
      SettingsUi.SaveStatus {
        panel: pane
        x: pane.pad
        width: Math.min(implicitWidth,Math.max(0,resetBasic.x-x))
        anchors.verticalCenter: parent.verticalCenter
      }
      SettingsUi.Action {
        id: resetBasic
        objectName: "resetBasic"
        anchors.right: parent.right
        anchors.rightMargin: pane.pad
        anchors.verticalCenter: parent.verticalCenter
        textSize: Style.font.body
        text: pane.t("resetBasic")
        icon: "󰦛"
        enabled: pane.resetKeys.length > 0
        tip: pane.t("resetBasicPrompt")
        onClicked: pane.action("sectionReset")
      }
    }
    Item {
      anchors.top: header.bottom
      anchors.left: sidebar.right
      anchors.right: parent.right
      anchors.bottom: footer.top
      anchors.margins: pane.pad
      anchors.topMargin: Style.space(pane.shortPanel ? 6 : 12)
      anchors.bottomMargin: Style.space(9)
      Item {
        id: trail
        width: parent.width
        visible: pane.section !== "quick"
        height: visible ? Style.space(42) : 0
        Row {
          width: parent.width
          visible: pane.showTabs
          spacing: Style.space(4)
          Repeater {
            id: sections
            model: pane.showTabs ? pane.category.tabs : []
            SettingsUi.Action {
              required property var modelData
              required property int index
              objectName: "tab." + modelData[0]
              width: Math.floor((parent.width - parent.spacing * (sections.count-1)) / Math.max(1,sections.count))
              height: Style.space(32)
              text: pane.t(modelData[1] || modelData[0])
              textSize: Style.font.body
              tip: pane.t(modelData[0])
              selected: modelData[0] === pane.currentPage
              activeFocusOnTab: selected || activeFocus
              Accessible.role: Accessible.PageTab
              Accessible.selected: selected
              onClicked: pane.openPage(modelData[0])
              Keys.onLeftPressed: sections.itemAt((index+sections.count-1)%sections.count).forceActiveFocus()
              Keys.onRightPressed: sections.itemAt((index+1)%sections.count).forceActiveFocus()
            }
          }
        }
        SettingsUi.Action {
          id:backButton
          visible: !pane.showTabs
          width: height
          icon: "󰁍"
          tip: pane.t("back")
          onClicked: pane.back()
        }
        SettingsUi.Action {
          id:ancestor
          x: backButton.width
          visible: !pane.showTabs && !pane.narrow && !pane.scope && pane.parentPage !== pane.section
          width: visible ? Math.min(implicitWidth,parent.width*0.39) : 0
          text: pane.t(pane.parentPage || pane.tabs[pane.tab])+"  ›"
          ink:pane.muted
          textSize:Style.font.body
          onClicked:pane.back()
        }
        SettingsUi.Label {
          visible: !pane.showTabs
          x: ancestor.x + ancestor.width + Style.space(5)
          width: parent.width - x - clear.width
          height: Style.space(36)
          text: pane.trial ? pane.t("tryValue") : pane.scope ? pane.subject : pane.t(pane.section)
          font.pixelSize: Style.font.title
          font.bold: true
        }
        SettingsUi.Action {
          id: clear
          width: visible ? implicitWidth : 0
          visible: !!pane.scope && !pane.draft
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
        height: visible ? Style.space(pane.shortPanel ? 90 : pane.basic ? 108 : pane.tab === 3 ? 150 : 116) : 0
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
        objectName: "settingsScroll"
        contentHeight: form.height + (resetSectionButton.visible ? Style.space(40) : 0)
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
        SettingsUi.Action {
          id: resetSectionButton
          y: form.height
          width: form.width
          visible: !pane.basic && pane.resetKeys.length > 0
          icon:"󰦛"
          text:pane.t("sectionReset")
          ink:pane.muted
          onActiveFocusChanged:pane.follow(this)
          onClicked:pane.action("sectionReset")
        }
      }
    }
  }
  SettingsUi.Picker { id: picker; panel: pane }
  SettingsUi.Search { id: finder; panel: pane }
  SettingsUi.SettingHelp { id:help; panel:pane }
  ConfirmDialog {
    id: dialog
    anchors.fill: parent
    opened: !!pane.confirmation
    message: pane.confirmation === "sectionReset" ? pane.t(pane.basic ? "resetBasicPrompt" : "sectionPrompt") : pane.t("panel." + pane.confirmation + "Prompt")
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
      if (pane.confirmation === "sectionReset") pane.resetSection()
      else if (pane.confirmation === "reset" ? pane.prefs.apply({}, true) : pane.prefs.importConfig()) {
        pane.lastAdvanced = {tab:0,page:""}
        pane.go(0,pane.opts.settingsMode === "basicMode" ? "quick" : "")
      }
      canceled()
    }
  }
}
