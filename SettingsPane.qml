import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "Config.js" as Config

BorderSurface {
  id: pane
  required property var controller
  readonly property var prefs: controller.preferences
  readonly property var opts: controller.options
  // Only the sample uses the OSD locale. The panel is always Russian or English.
  Local.PluginStrings {
    id: panelStrings
    preference: pane.opts.settingsLanguage
    system: pane.controller.translations.system
  }
  LayoutMirroring.enabled: false
  LayoutMirroring.childrenInherit: true
  property int tab: 0
  property int sample: 0
  property var lockSample: ({kind: "num", device: {capsLock: false, numLock: true}})
  function showLock(kind, external) {
    if (external) {
      controller.previewLock(kind)
      lockSample = controller.lockCard
    } else {
      const device = Object.assign({}, lockSample.device)
      device[kind + "Lock"] = !device[kind + "Lock"]
      lockSample = {kind, device}
    }
    sample++
  }
  function playSample(external) {
    if (tab === 4) {
      const kind = lockSample.kind === "caps" ? "num" : "caps"
      showLock(kind, external)
    } else {
      sample++
      if (external) controller.demo()
    }
  }
  property string confirmAction: ""
  readonly property int pad: Style.space(18)
  readonly property int gap: Style.space(7)
  readonly property int rowHeight: Style.space(32)
  readonly property color ink: Commons.Color.popups.text
  readonly property color accent: Commons.Color.accent
  color: Commons.Color.popups.background
  radius: Style.cornerRadius
  borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, 1)
  function t(key) {
    if (key === "capsLock") return "Caps Lock"
    if (key === "numLock") return "Num Lock"
    return panelStrings.t(key)
  }
  function names(keys) {
    return keys.map(k => panelStrings.t("choice." + k, k[0].toUpperCase() + k.slice(1)))
  }
  function set(key, value) { prefs.update(key, value); confirmAction = "" }
  function confirm(action) {
    if (confirmAction !== action) { confirmAction = action; cancel.restart(); return }
    confirmAction = ""
    if (action === "reset") prefs.apply({}, true)
    if (action === "import") prefs.importConfig()
  }
  Timer { id: cancel; interval: 4000; onTriggered: pane.confirmAction = "" }
  onTabChanged: { scroll.contentY = 0; confirmAction = "" }
  function follow(item) {
    if (!item.activeFocus || !item.parent) return
    const y = item.mapToItem(scroll.contentItem, 0, 0).y
    if (y < scroll.contentY) scroll.contentY = Math.max(0, y)
    if (y + item.height > scroll.contentY + scroll.height)
      scroll.contentY = Math.min(scroll.contentHeight - scroll.height, y + item.height)
  }
  MouseArea { anchors.fill: parent }
  component Label: Text {
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    color: pane.ink
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
  }
  component Action: Button {
    focusable: true
    bordered: true
    foreground: selected ? pane.accent : pane.ink
    background: selected ? Util.alpha(pane.accent, 0.13) : "transparent"
    height: pane.rowHeight
    horizontalPadding: Style.space(7)
    onActiveFocusChanged: if (activeFocus && parent && parent.parent && isInScroll) pane.follow(this)
    property bool isInScroll: false
  }
  component Choice: Row {
    id: choice
    required property string option
    required property var values
    property var display: pane.names(values)
    property var current: pane.opts[option]
    property var update: value => pane.set(option, value)
    width: parent.width
    spacing: pane.gap
    Label { width: Math.round(choice.width * 0.245); height: pane.rowHeight; text: pane.t(choice.option) }
    Repeater {
      model: choice.values
      Action {
        required property int index
        required property var modelData
        isInScroll: true
        width: Math.floor((choice.width * 0.755 - 1) / choice.values.length - pane.gap)
        text: String(choice.display[index])
        selected: modelData === choice.current
        fontSize: Style.font.bodySmall
        horizontalPadding: Style.space(2)
        onClicked: choice.update(modelData)
      }
    }
  }
  component Check: Toggle {
    id: toggle
    required property string option
    width: parent.width
    height: pane.rowHeight + Style.space(4)
    titleSize: Style.font.body
    label: pane.t(option)
    checked: pane.opts[option]
    foreground: pane.ink
    onClicked: pane.set(option, !checked)
    onActiveFocusChanged: pane.follow(toggle)
  }
  component Range: Row {
    id: range
    required property string option
    required property int low
    required property int high
    property int stepSize: 1
    property string suffix: ""
    width: parent.width
    spacing: pane.gap
    Label { width: range.width * 0.34; height: pane.rowHeight; text: pane.t(range.option) }
    PanelSlider {
      id: slider
      width: range.width * 0.46
      height: pane.rowHeight
      minimum: range.low
      maximum: range.high
      step: range.stepSize
      integer: true
      activeFocusOnTab: true
      value: pane.opts[range.option]
      fillColor: pane.accent
      knobColor: activeFocus ? pane.ink : pane.accent
      trackColor: Util.alpha(pane.ink, 0.17)
      onActiveFocusChanged: pane.follow(slider)
      function put(v) { pane.set(range.option, Math.max(minimum, Math.min(maximum, Math.round(v / step) * step))) }
      onMoved: v => put(v)
      onReleased: v => put(v)
      Keys.onLeftPressed: put(value - step)
      Keys.onRightPressed: put(value + step)
    }
    Label {
      width: range.width * 0.2 - pane.gap * 2
      height: pane.rowHeight
      horizontalAlignment: Text.AlignRight
      text: String(slider.value) + (range.suffix === " ms" && panelStrings.language === "ru" ? " мс" : range.suffix)
    }
  }
  Column {
    anchors.fill: parent
    anchors.margins: pane.pad
    spacing: pane.gap
    Row {
      id: heading
      width: parent.width
      spacing: pane.gap
      Label {
        text: "󰌌   Language OSD_nt"
        font.bold: true
        font.pixelSize: Style.font.title
        width: Math.max(0, heading.width - languageSwitch.width - preview.width - close.width - 3 * pane.gap)
        height: pane.rowHeight
      }
      Rectangle {
        id: languageSwitch
        readonly property int inset: Style.space(3)
        readonly property int cell: Style.space(39)
        readonly property int current: Config.choices.settingsLanguage.indexOf(panelStrings.language)
        width: 2 * (cell + inset)
        height: pane.rowHeight
        radius: Math.min(pane.radius, height / 2)
        color: Util.mix(pane.color, pane.ink, 0.07)
        border.color: Util.alpha(pane.ink, 0.2)
        function choose(index) {
          if (current !== index) pane.set("settingsLanguage", Config.choices.settingsLanguage[index])
          languages.itemAt(index).forceActiveFocus()
        }
        Rectangle {
          x: languageSwitch.inset + languageSwitch.current * width
          y: languageSwitch.inset
          width: languageSwitch.cell
          height: parent.height - 2 * y
          radius: Math.max(0, parent.radius - y)
          color: Util.alpha(pane.accent, 0.24)
          Behavior on x {
            NumberAnimation {
              duration: pane.opts.animationsEnabled && !Style.reduceMotion ? Style.duration(145) : 0
              easing.type: Easing.OutCubic
            }
          }
        }
        Repeater {
          id: languages
          model: Config.choices.settingsLanguage
          Action {
            required property string modelData
            required property int index
            readonly property bool chosen: languageSwitch.current === index
            x: languageSwitch.inset + index * width
            y: languageSwitch.inset
            width: languageSwitch.cell
            height: languageSwitch.height - 2 * y
            radius: Math.max(0, languageSwitch.radius - y)
            horizontalPadding: 0
            bordered: false
            foreground: chosen ? pane.accent : pane.ink
            text: modelData.toUpperCase()
            tooltipText: modelData === "ru" ? "Настройки на русском" : "Settings in English"
            activeFocusOnTab: chosen
            Accessible.role: Accessible.RadioButton
            Accessible.name: tooltipText
            Accessible.checked: chosen
            Accessible.onPressAction: clicked()
            onClicked: languageSwitch.choose(index)
            Keys.onLeftPressed: languageSwitch.choose(0)
            Keys.onRightPressed: languageSwitch.choose(1)
          }
        }
      }
      Action {
        id: preview
        width: Style.space(92)
        text: pane.t("preview")
        selected: true
        onClicked: pane.playSample(true)
      }
      Action { id: close; text: "󰅖"; width: height; onClicked: pane.controller.settingsOpen = false }
    }
    Rectangle {
      id: stage
      width: parent.width
      height: Style.space(106)
      radius: pane.radius
      color: Util.mix(pane.color, pane.accent, 0.09)
      clip: true
      MouseArea { anchors.fill: parent; onClicked: pane.playSample(false) }
      Local.LayoutIndicator {
        id: sampleCard
        anchors.centerIn: parent
        scale: Math.min(1, (parent.width - pane.pad) / Math.max(1,width), (parent.height - pane.gap) / Math.max(1,height))
        options: pane.opts
        translations: pane.controller.translations
        rows: pane.tab !== 4 ? ["layout"] : !pane.opts.combineLocks ? [pane.lockSample.kind]
          : pane.lockSample.kind === "caps" ? ["num", "caps"] : ["caps", "num"]
        caps: pane.tab === 4 && pane.lockSample.device.capsLock
        num: pane.tab === 4 && pane.lockSample.device.numLock
        labels: pane.controller.codes.length > 1 ? pane.controller.codes : ["EN", "RU"]
        selection: pane.sample % labels.length
        expanded: expand.running
        sequence: pane.sample
        dwell: pane.tab === 4 ? pane.opts.lockDuration : pane.opts.displayDuration
        Timer { id: expand; interval: 680 }
        onSequenceChanged: if (sequence > 0) expand.restart()
      }
    }
    Row {
      id: tabs
      width: parent.width
      spacing: pane.gap
      Repeater {
        model: ["appearance", "position", "motion", "behavior", "indicators"]
        Action {
          required property string modelData
          required property int index
          text: pane.t(modelData)
          selected: pane.tab === index
          width: (tabs.width - 4 * pane.gap) / 5
          fontSize: Style.font.bodySmall
          horizontalPadding: Style.space(2)
          onClicked: pane.tab = index
        }
      }
    }
    Flickable {
      id: scroll
      width: parent.width
      height: Math.max(1, parent.height - heading.height - tabs.height - stage.height - footer.height - feedback.height - 5 * pane.gap)
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      contentWidth: width
      contentHeight: form.implicitHeight
      Controls.ScrollBar.vertical: Controls.ScrollBar { policy: Controls.ScrollBar.AsNeeded }
      Column {
        id: form
        width: scroll.width - Style.space(12)
        spacing: pane.gap
        Column {
          visible: pane.tab === 0
          width: parent.width
          spacing: pane.gap
          Choice {
            option: "uiLanguage"
            values: Config.choices.uiLanguage
            display: [pane.t("systemLanguage"), "Русский", "English"]
          }
          Choice {
            option: "preset"
            values: Object.keys(Config.presets)
            update: v => pane.prefs.apply(Object.assign({}, pane.prefs.values, Config.presets[v]), false)
          }
          Choice { option: "style"; values: Config.styles }
          Choice { option: "material"; values: Config.materials }
          Range { option: "size"; low: 75; high: 150; stepSize: 5; suffix: "%" }
          Check { option: "showIcon" }
          Check { option: "showLabel" }
          Check { option: "showAllLayouts" }
          Check { option: "followSystemCorners" }
        }
        Column {
          visible: pane.tab === 1
          width: parent.width
          spacing: pane.gap
          Grid {
            columns: 3
            anchors.horizontalCenter: parent.horizontalCenter
            LayoutMirroring.enabled: false
            LayoutMirroring.childrenInherit: true
            spacing: Style.space(4)
            Repeater {
              model: Config.positions
              Action {
                required property string modelData
                required property int index
                isInScroll: true
                width: Style.space(72)
                selected: pane.opts.position === modelData
                text: selected ? "●" : ["↖","↑","↗","←","·","→","↙","↓","↘"][index]
                onClicked: { pane.set("position", modelData); pane.controller.preview() }
              }
            }
          }
          Range { option: "marginX"; low: 0; high: 96; suffix: " px" }
          Range { option: "marginY"; low: 0; high: 96; suffix: " px" }
          Check { option: "avoidOverlaps" }
          Check { option: "activeMonitorOnly" }
          Choice {
            option: "monitor"
            values: [""].concat(pane.controller.monitors)
            display: [pane.t("auto")].concat(pane.controller.monitors)
            update: v => { pane.set("monitor", v); pane.controller.preview() }
          }
        }
        Column {
          visible: pane.tab === 2
          width: parent.width
          spacing: pane.gap
          Choice { option: "motion"; values: Config.choices.motion; update: v => { pane.set("motion", v); pane.sample++ } }
          Range { option: "displayDuration"; low: 250; high: 10000; stepSize: 50; suffix: " ms" }
          Range { option: "animationIn"; low: 0; high: 280; stepSize: 10; suffix: " ms" }
          Range { option: "animationSwitch"; low: 0; high: 280; stepSize: 10; suffix: " ms" }
          Range { option: "animationOut"; low: 0; high: 280; stepSize: 10; suffix: " ms" }
          Check { option: "animationsEnabled" }
          Check { option: "combineLayout" }
          Check { option: "rowMotion" }
          Check { option: "smoothResize" }
          Check { option: "fadeNames" }
          Check { option: "adaptiveTimer" }
          Check { option: "adaptiveSpeed" }
          Check { option: "progress" }
        }
        Column {
          visible: pane.tab === 3
          width: parent.width
          spacing: pane.gap
          Check { option: "smart" }
          Choice { option: "fullscreen"; values: Config.choices.fullscreen; display: [pane.t("auto"), pane.names(["micro"])[0], pane.t("hide")] }
          Choice { option: "games"; values: Config.choices.games; display: [pane.t("auto"), pane.names(["micro"])[0], pane.t("hide")] }
          Check { option: "showOnStartup" }
          Action {
            isInScroll: true
            width: parent.width
            text: pane.t("advanced") + "  ·  JSON"
            onClicked: {
              pane.controller.settingsOpen = false
              Quickshell.execDetached(["omarchy-launch-editor", pane.prefs.path])
            }
          }
        }
        Column {
          visible: pane.tab === 4
          width: parent.width
          spacing: pane.gap
          Check { option: "capsLock" }
          Check { option: "numLock" }
          Check { option: "lockColors" }
          Check { option: "combineLocks" }
          Check { option: "layoutLocks" }
          Range { option: "lockDuration"; low: 250; high: 10000; stepSize: 50; suffix: " ms" }
          Choice {
            option: "preview"
            values: ["caps", "num"]
            display: ["󰘲  Caps Lock", "󰎠  Num Lock"]
            update: kind => pane.showLock(kind, true)
          }
        }
      }
    }
    Label {
      id: feedback
      width: parent.width
      height: Style.space(17)
      font.pixelSize: Style.font.bodySmall
      color: pane.prefs.problem ? Commons.Color.warning : pane.ink
      text: pane.prefs.problem ? pane.t("error") + ": " + pane.prefs.problem
        : pane.confirmAction ? pane.t("confirm") : pane.prefs.notice ? pane.t(pane.prefs.notice) : pane.t("autosave")
    }
    Row {
      id: footer
      width: parent.width
      spacing: pane.gap
      Repeater {
        model: ["reset", "import", "export"]
        Action {
          required property string modelData
          width: (footer.width - 2 * pane.gap) / 3
          selected: pane.confirmAction === modelData
          text: pane.t(modelData)
          onClicked: if (modelData === "export") pane.prefs.exportConfig(); else pane.confirm(modelData)
        }
      }
    }
  }
}
