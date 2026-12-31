import QtQuick
import qs.Commons
import qs.Ui as Ui
import "../Config.js" as Config

// Only instantiate the active page. Controls read resolved values and write
// individual overrides, leaving unrelated profiles and manual settings intact.
Loader {
  id: pages
  required property var panel
  readonly property var opts: panel.opts
  sourceComponent: [appearance, positionPage, motion, indicators, behavior][panel.tab]

  component Heading: Item {
    required property string title
    property bool first: false
    width: parent.width
    height: Style.space(first ? 31 : 39)
    Rectangle {
      visible: !parent.first
      x: Style.space(9); y: Style.space(6)
      width: parent.width - 2 * x; height: 1
      color: pages.panel.hairline
    }
    Label {
      x: Style.space(9)
      anchors.bottom: parent.bottom
      anchors.bottomMargin: Style.space(5)
      text: pages.panel.t("panel." + parent.title).toUpperCase()
      color: pages.panel.muted
      font.bold: true
      font.letterSpacing: Style.space(1)
      font.pixelSize: Style.font.bodySmall
    }
  }
  component ControlRow: Action {
    id: control
    required property string option
    property string hint: ""
    property string title: pages.panel.t(option)
    property int reserved: Style.space(60)
    width: parent.width
    height: Math.max(pages.panel.rowHeight, words.height + Style.space(10))
    objectName: option
    Accessible.name: title
    Accessible.description: hint
    onActiveFocusChanged: pages.panel.follow(control)
    Column {
      id: words
      x: Style.space(9)
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - control.reserved - x
      spacing: Style.space(3)
      Label { width: parent.width; text: control.title; wrapMode: Text.Wrap }
      Label {
        visible: !!control.hint
        width: parent.width
        text: control.hint
        color: pages.panel.muted
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap
      }
    }
  }
  component Pick: ControlRow {
    id: choice
    readonly property string value: option === "preset" ? Config.matchingPreset(pages.opts) : pages.opts[option]
    reserved: Math.round(width * 0.5)
    Accessible.role: Accessible.ComboBox
    Accessible.description: valueText.text
    onClicked: pages.panel.choose(choice, option)
    Label {
      id: valueText
      anchors.right: arrow.left
      anchors.rightMargin: Style.space(8)
      height: parent.height
      width: choice.reserved - Style.space(40)
      horizontalAlignment: Text.AlignRight
      text: pages.panel.label(choice.option, choice.value)
      color: pages.panel.accent
    }
    Label {
      id: arrow
      anchors.right: parent.right
      anchors.rightMargin: Style.space(9)
      height: parent.height
      text: "󰅀"
      color: pages.panel.muted
      font.pixelSize: Style.space(16)
    }
  }
  component Check: ControlRow {
    id: toggle
    property string testKey: ""
    reserved: Style.space(testKey ? 112 : 60)
    Accessible.role: Accessible.CheckBox
    Accessible.checked: track.checked
    onClicked: pages.panel.set(option, !track.checked)
    Ui.ToggleSwitch {
      id: track
      anchors.right: parent.right
      anchors.rightMargin: Style.space(9)
      anchors.verticalCenter: parent.verticalCenter
      foreground: checked ? pages.panel.accent : pages.panel.ink
      trackHeight: Style.space(19)
      interactive: false
      checked: pages.opts[toggle.option]
    }
    Action {
      visible: !!toggle.testKey
      width: height; height: Style.space(32)
      anchors.right: track.left
      anchors.rightMargin: Style.space(14)
      anchors.verticalCenter: parent.verticalCenter
      icon: "󰐊"
      ink: pages.panel.accent
      tip: pages.panel.t("panel.test").arg(toggle.title)
      onClicked: pages.panel.testLock(toggle.testKey)
      onActiveFocusChanged: pages.panel.follow(this)
    }
  }
  component Range: SliderField { panel: pages.panel }
  component More: Column {
    id: group
    required property string title
    property bool expanded: false
    onHeightChanged: if (expanded) pages.panel.reveal(group)
    default property alias entries: body.data
    width: parent.width
    children: [
      Action {
        objectName: group.title
        width: group.width
        height: pages.panel.rowHeight
        icon: group.expanded ? "󰅀" : "󰅂"
        alignLeft: true
        text: pages.panel.t(group.title)
        ink: pages.panel.muted
        textSize: Style.font.body
        Accessible.expanded: group.expanded
        onActiveFocusChanged: pages.panel.follow(this)
        onClicked: group.expanded = !group.expanded
      },
      Item {
        width: group.width
        height: group.expanded ? body.implicitHeight : 0
        clip: true
        enabled: group.expanded
        visible: height > 0
        Behavior on height { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
        Column {
          id: body
          x: Style.space(12)
          width: parent.width - x
        }
      }
    ]
  }
  Component {
    id: appearance
    Column {
      readonly property bool multiple: !["micro", "typography"].includes(pages.opts.style)
      Heading { title: "design"; first: true }
      Pick { option: "preset" }
      Pick { option: "style" }
      Pick { option: "material" }
      Range { option: "size"; step: 5; unit: "%" }
      Heading { title: "content" }
      Pick { option: "uiLanguage" }
      Check { option: "showIcon"; visible: parent.multiple }
      Check { option: "showLabel"; visible: pages.opts.style === "classic" }
      Check { option: "showAllLayouts"; visible: parent.multiple && pages.opts.motion !== "roll" }
      More {
        title: "advanced"
        Check { option: "followSystemCorners" }
      }
    }
  }
  Component {
    id: positionPage
    Column {
      Heading { title: "screen"; first: true }
      Check { option: "activeMonitorOnly" }
      Pick {
        option: "monitor"
        visible: pages.opts.activeMonitorOnly
        hint: !pages.opts.monitor ? pages.panel.t("panel.autoHint") : ""
      }
      Check { option: "avoidOverlaps" }
      Heading { title: "margins"; visible: pages.opts.position !== "center" }
      Range { option: "marginX"; unit: "px"; visible: /left$|right$/.test(pages.opts.position) }
      Range { option: "marginY"; unit: "px"; visible: /^top|^bottom/.test(pages.opts.position) }
    }
  }
  Component {
    id: motion
    Column {
      Heading { title: "display"; first: true }
      Check { option: "animationsEnabled" }
      Pick { option: "motion"; title: pages.panel.t("panel.effect"); enabled: pages.opts.animationsEnabled }
      Range { option: "displayDuration"; step: 50 }
      Check { option: "adaptiveSpeed"; enabled: pages.opts.animationsEnabled }
      Check { option: "adaptiveTimer"; tip: pages.panel.t("panel.timeHint") }
      Heading { title: "combined" }
      Check { option: "combineLayout" }
      Check { option: "smoothResize"; enabled: pages.opts.animationsEnabled }
      More {
        title: "panel.timings"
        enabled: pages.opts.animationsEnabled
        Range { option: "animationIn"; step: 10 }
        Range { option: "animationSwitch"; step: 10 }
        Range { option: "animationOut"; step: 10 }
      }
      More {
        title: "panel.effects"
        enabled: pages.opts.animationsEnabled
        Check { option: "rowMotion" }
        Check { option: "fadeNames" }
        Check { option: "progress" }
      }
    }
  }
  Component {
    id: indicators
    Column {
      Heading { title: "keys"; first: true }
      Check { option: "capsLock"; testKey: "caps"; title: "󰌎   Caps Lock" }
      Check { option: "numLock"; testKey: "num"; title: "󰎠   Num Lock" }
      Heading { title: "display" }
      Range { option: "lockDuration"; step: 50 }
      Check { option: "lockColors" }
      Check { option: "combineLocks" }
      Check { option: "layoutLocks" }
    }
  }
  Component {
    id: behavior
    Column {
      Heading { title: "profiles"; first: true }
      Check { option: "smart"; hint: pages.panel.t("panel.smartHint") }
      Pick { option: "fullscreen" }
      Pick { option: "games" }
      Heading { title: "general" }
      Check { option: "showOnStartup" }
      More {
        title: "advanced"
        Action {
          width: parent.width
          alignLeft: true
          icon: "󰘦"
          text: pages.panel.t("panel.open")
          onActiveFocusChanged: pages.panel.follow(this)
          onClicked: pages.panel.action("open")
        }
      }
    }
  }
}
