import QtQuick
import qs.Commons
import qs.Ui as Ui
import "../Config.js" as Config
import ".." as Plugin

// Only instantiate the active page. Controls read resolved values and write
// individual overrides, leaving unrelated profiles and manual settings intact.
Loader {
  id: pages
  required property var panel
  readonly property var opts: panel.opts
  sourceComponent: !panel.section ? [appearance,positionPage,motion,indicators,behavior][panel.tab]
    : ({designer:designerPage,bar:barPage,mini:miniPage,stream:streamPage,tools:toolsPage,
        quick:quickPage,cursor:cursorPage,interfacePage:interfacePage,trial:trialPage,changed:changesPage,recentChanges:changesPage,profileList:profilesPage,
        favorites:favoritesPage,compare:comparePage,wizard:comparePage,gallery:galleryPage,
        history:consolePage,stats:consolePage,diagnostics:consolePage,convert:convertPage,
        palette:palettePage,layouts:layoutsPage,avoidance:avoidancePage,zones:zonesPage,
        profile:profilePage,tuning:tuningPage,devices:devicesPage,sounds:soundsPage,news:newsPage})[panel.section] || libraryPage
  Component { id: newsPage; News { panel: pages.panel } }
  Component { id: libraryPage; Library { panel: pages.panel } }
  Component {
    id:profilesPage
    Column {
      Link { page:"apps" }
      Link { page:"screens" }
      Link { page:"workspaces" }
      Link { page:"languages" }
      Link { page:"themes" }
      Link { page:"stream" }
      Note { text:pages.panel.t("activeRules"); font.bold:true }
      Overrides { panel:pages.panel }
    }
  }
  component Conflict: Column {
    width:parent.width
    visible:pages.opts.miniTyping && (pages.opts.hideOnType || pages.opts.miniHide)
    Note { text:pages.panel.t("conflict") }
    Link { page:"fixConflict"; activate:() => pages.panel.set("miniTyping",false) }
    Link { page:"mini"; visible:pages.panel.section !== "mini" }
  }
  component Advice:Column {
    width:parent.width
    visible:!pages.opts.hideAdvice && !pages.opts.hideOnType && ["caret","adaptive"].includes(pages.opts.placement)
    Note { text:pages.panel.t("advice") }
    Flow {
      width:parent.width
      Action {
        text:pages.panel.t("enableNow"); selected:true
        onClicked:pages.panel.write({hideOnType:true,typingEffect:"instant"})
      }
      Action { text:pages.panel.t("neverSuggest"); onClicked:pages.panel.set("hideAdvice",true) }
    }
  }
  Component {
    id:quickPage
    Column {
      Heading { title:"design"; first:true }
      Pick { option:"style" }
      Range { option:"size"; unit:"%" }
      Pick { option:"placement" }
      Heading { title:"groupInput" }
      Range { option:"displayDuration"; step:50 }
      Check { option:"hideOnType" }
      Check { option:"animationsEnabled" }
      Check { option:"soundEnabled" }
      Heading { title:"indicators" }
      Flow {
        width: parent.width
        readonly property real cell: width < Style.space(405) || pages.opts.helpLevel === "fullHelp" ? width : Math.floor(width/2)
        Check { option:"capsLock"; width:parent.cell }
        Check { option:"numLock"; width:parent.cell }
      }
    }
  }
  Component {
    id:interfacePage
    Column {
      Pick { option:"helpLevel" }
      Pick { option:"density" }
      Pick { option:"rightClick" }
      Check { option:"rememberPage" }
      Check { option:"hideAdvice" }
      Note { text:pages.panel.t("keyHelp") }
      Link { page:"changed" }
      Link { page:"recentChanges" }
    }
  }
  Component {
    id:cursorPage
    Column {
      TypingLab { panel:pages.panel }
      Check { option:"hideOnType" }
      Pick { option:"typingEffect"; requiresKey:"hideOnType" }
      Pick { option:"typingTrigger" }
      Note { text:pages.panel.t(pages.opts.typingTrigger === "edits" ? "editsHint" : "motionHint") }
      Conflict {}
      Pick { option:"placement" }
      AnchorOptions {}
      Advice {}
      Link { page:"mini" }
      Link { page:"diagnostics" }
    }
  }
  Component {
    id:trialPage
    Column {
      readonly property string key:pages.panel.trialKey
      Note { text:pages.panel.t("tryHint") }
      Loader {
        width:parent.width
        sourceComponent:Config.choices[parent.key] ? trialPick : Config.numbers[parent.key] ? trialRange : trialCheck
        Component { id:trialPick; Pick { option:pages.panel.trialKey } }
        Component { id:trialCheck; Check { option:pages.panel.trialKey } }
        Component {
          id:trialRange
          Range {
            option:pages.panel.trialKey
            unit:/Duration$|^animation/.test(option) ? panel.t("panel.ms") : /Gap$|^margin|^travel|^outlineWidth|^cornerSize/.test(option) ? "px" : "%"
          }
        }
      }
      Note { text:pages.panel.describe(pages.panel.trialKey) }
      Loader {
        width:parent.width
        active:/^typing|^mini|^hideOnType|^pointerGap|^side|^placement|^smartSide/.test(pages.panel.trialKey)
        sourceComponent:TypingLab { panel:pages.panel }
      }
      Link { page:"trialPreview"; icon:"󰐊"; activate:() => pages.panel.trialDemo() }
      Row {
        width:parent.width
        Link { page:"apply"; selected:true; width:parent.width/2; activate:() => pages.panel.endTrial(true) }
        Link { page:"panel.cancel"; width:parent.width/2; activate:() => pages.panel.endTrial(false) }
      }
    }
  }
  Component { id:changesPage; Changes { panel:pages.panel } }
  component Note: Label {
    x: Style.space(9)
    width: parent.width - x*2
    wrapMode: Text.Wrap
    topPadding: Style.space(7)
    bottomPadding: topPadding
    color: pages.panel.muted
    font.pixelSize: Style.font.body
  }
  component Link: Action {
    required property string page
    width: parent.width
    height: pages.panel.rowHeight
    objectName: page
    text: pages.panel.t(page)
    alignLeft: true
    icon: "󰅂"
    onActiveFocusChanged: pages.panel.follow(this)
    property var activate: () => pages.panel.navigate(page)
    onClicked: activate()
  }

  component Heading: Item {
    required property string title
    property bool first: false
    width: parent.width
    height: Style.space(pages.panel.basic ? (first ? 26 : 32) : first ? 31 : 39)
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
      text: pages.panel.basic ? pages.panel.t(parent.title) : pages.panel.t("panel." + parent.title).toUpperCase()
      color: pages.panel.accent
      font.bold: true
      font.letterSpacing: pages.panel.basic ? 0 : Style.space(1)
      font.pixelSize: pages.panel.basic ? Style.font.body : Style.font.bodySmall
    }
  }
  component ControlRow: Action {
    id: control
    required property string option
    property string hint: ""
    property string requiresKey: ""
    property bool requiresOff: false
    readonly property bool blocked: !!requiresKey && !!pages.opts[requiresKey] === requiresOff
    readonly property string explanation: blocked ? pages.panel.t(requiresOff ? "turnOff" : "needs").arg(pages.panel.t(requiresKey))
      : pages.opts.helpLevel === "fullHelp" ? info.description || hint : hint
    property string title: pages.panel.t(option)
    property int reserved: Style.space(60)
    width: parent.width
    height: Math.max(pages.panel.rowHeight, words.height + Style.space(10))
    objectName: option
    Accessible.name: title
    Accessible.description: explanation || info.description
    onActiveFocusChanged: pages.panel.follow(control)
    onResetRequested: pages.panel.context(option)
    Info { id:info; panel:pages.panel; option:control.option; anchors.verticalCenter:parent.verticalCenter }
    Column {
      id: words
      x: info.visible ? info.width + Style.space(3) : Style.space(9)
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width - control.reserved - x
      spacing: Style.space(3)
      Label { width: parent.width; text: control.title; wrapMode: Text.Wrap; opacity:control.blocked ? 0.6 : 1 }
      Label {
        visible: !!control.explanation
        width: parent.width
        text: control.explanation
        color: control.blocked ? pages.panel.accent : pages.panel.muted
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.Wrap
      }
    }
  }
  component Pick: ControlRow {
    id: choice
    readonly property string value: option === "preset" ? Config.matchingPreset(pages.opts) : pages.opts[option]
    property bool playable: false
    reserved: Math.round(width * (playable ? 0.58 : 0.5))
    Accessible.role: Accessible.ComboBox
    Accessible.description: valueText.text+" "+(explanation || pages.panel.describe(option))
    onClicked: if (blocked) pages.panel.openKey(requiresKey); else pages.panel.choose(choice, option)
    Rectangle {
      anchors.right: parent.right
      anchors.rightMargin: Style.space(choice.playable ? 40 : 4)
      anchors.verticalCenter: parent.verticalCenter
      width: choice.reserved - anchors.rightMargin - Style.space(6)
      height: Math.min(pages.panel.rowHeight-Style.space(5),Style.space(32))
      radius: Math.min(Style.cornerRadius,Style.space(6))
      color: Util.alpha(pages.panel.ink, choice.blocked ? 0.025 : 0.055)
    }
    Label {
      id: valueText
      anchors.right: arrow.left
      anchors.rightMargin: Style.space(8)
      opacity: choice.blocked ? 0.5 : 1
      height: parent.height
      width: choice.reserved - Style.space(choice.playable ? 80 : 40)
      horizontalAlignment: Text.AlignHCenter
      text: pages.panel.label(choice.option, choice.value)
      color: pages.panel.ink
    }
    Label {
      id: arrow
      anchors.right: parent.right
      anchors.rightMargin: Style.space(choice.playable ? 45 : 9)
      height: parent.height
      text: "󰅀"
      color: pages.panel.muted
      font.pixelSize: Style.space(16)
    }
    Action {
      visible: choice.playable
      anchors.right: parent.right
      width: height; height: pages.panel.rowHeight
      anchors.verticalCenter:parent.verticalCenter
      icon: "󰐊"
      tip: pages.panel.t("preview")
      onClicked: pages.panel.controller.sound(choice.option.replace("Sound",""),choice.option !== "offSound")
      onActiveFocusChanged: pages.panel.follow(this)
    }
  }
  component Check: ControlRow {
    id: toggle
    property string testKey: ""
    reserved: Style.space(testKey ? 112 : 60)
    Accessible.role: Accessible.CheckBox
    Accessible.checked: track.checked
    onClicked: if (blocked) pages.panel.openKey(requiresKey); else pages.panel.set(option, !track.checked)
    Ui.ToggleSwitch {
      id: track
      opacity: toggle.blocked ? 0.45 : 1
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
  component Coordinates: Column {
    width: parent.width
    visible: pages.opts.placement === "free"
    Link {
      page: "move"
      icon: "󰆾"
      selected: true
      activate: () => { pages.panel.placing = true }
    }
    Repeater {
      model: ["freeX","freeY"]
      Field {
        required property string modelData
        panel: pages.panel; option: modelData; title: panel.t(option)+" (%)"
        value: String(pages.opts[option])
        limit: 8
        valid: s => /^\d{1,3}([.,]\d{1,4})?$/.test(s) && Number(s.replace(",","."))<=100
        onCommit: text => pages.panel.set(option,Number(text.replace(",",".")))
        onReset: pages.panel.resetOption(option)
      }
    }
    Check { option:"snap" }
  }
  component AnchorOptions: Column {
    width: parent.width
    visible: ["caret","pointer","adaptive"].includes(pages.opts.placement)
    Pick { option:"side" }
    Range { option:"pointerGap"; unit:"px" }
    Check { option:"followPointer"; visible: pages.opts.placement === "pointer" }
    Pick { option:"caretFallback"; visible: pages.opts.placement === "caret" }
    Check { option:"smartSide"; visible: pages.opts.side === "auto" && pages.opts.placement !== "adaptive" }
    Note {
      visible: pages.opts.placement === "caret"
      text: pages.panel.t(pages.opts.caretFallback === "recent" ? "recentHint" : "caretHint")
    }
  }
  component More: Column {
    id: group
    required property string title
    property bool expanded: false
    Connections {
      target: pages.panel
      function onHighlightChanged() {
        if (body.children.some(c => c.objectName === pages.panel.highlight && c.objectName)) group.expanded = true
      }
    }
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
      readonly property bool multiple: ["dynamic","minimal","classic","underline"].includes(pages.opts.style)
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
      Flow {
        width: parent.width
        Link { width: parent.width/2; page:"layouts"; icon:"󰌌" }
        Link { width: parent.width/2; page:"compare"; icon:"󰍉" }
      }
      Link { page:"languages" }
    }
  }
  Component {
    id: positionPage
    Column {
      Heading { title: "screen"; first: true }
      Pick { option:"placement" }
      Pick { option:"position"; visible:pages.opts.placement === "window" }
      Coordinates {}
      AnchorOptions {}
      Check { option: "activeMonitorOnly" }
      Pick {
        option: "monitor"
        visible: pages.opts.activeMonitorOnly
        hint: !pages.opts.monitor ? pages.panel.t("panel.autoHint") : ""
      }
      Check { option: "avoidOverlaps" }
      Heading { title: "margins"; visible: pages.opts.placement !== "free" && pages.opts.position !== "center" }
      Range { option: "marginX"; unit: "px"; visible: pages.opts.placement !== "free" && /left$|right$/.test(pages.opts.position) }
      Range { option: "marginY"; unit: "px"; visible: pages.opts.placement !== "free" && /^top|^bottom/.test(pages.opts.position) }
    }
  }
  Component {
    id: motion
    Column {
      Heading { title: "display"; first: true }
      Check { option: "animationsEnabled" }
      Pick { option: "motion"; title: pages.panel.t("panel.effect"); requiresKey:"animationsEnabled" }
      Range { option: "displayDuration"; step: 50 }
      Check { option: "adaptiveSpeed"; requiresKey:"animationsEnabled" }
      Check { option: "adaptiveTimer" }
      Heading { title: "combined" }
      Check { option: "combineLayout" }
      Check { option: "smoothResize"; requiresKey:"animationsEnabled" }
      More {
        title: "advanced"
        visible: pages.opts.animationsEnabled
        Range { option: "animationIn"; step: 10 }
        Range { option: "animationSwitch"; step: 10 }
        Range { option: "animationOut"; step: 10 }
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
      Check { option:"persistentCaps" }
      Link { page:"mini" }
      Link { page:"sounds"; icon:"󰕾" }
    }
  }
  Component {
    id: behavior
    Column {
      Heading { title: "profiles"; first: true }
      Check { option: "smart"; hint: pages.panel.t("panel.smartHint") }
      Pick { option: "fullscreen" }
      Pick { option: "games" }
      Link { page:"themes"; icon:"󰏘" }
      Pick { option:"memory" }
      Check { option:"hideOnType" }
      Link { page:"cursor" }
      Pick { option:"dndMode" }
      Link { page:"stream" }
      Link { page:"tools" }
      Heading { title: "general" }
      Check { option: "showOnStartup" }
      Link { page:"presets"; icon:"󰠘" }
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
  Component {
    id: avoidancePage
    Column {
      Check { option:"respectBar" }
      Check { option:"avoidOverlaps" }
      Check { option:"avoidDock"; requiresKey:"avoidOverlaps" }
      Check { option:"avoidOsd"; requiresKey:"avoidOverlaps" }
      Check { option:"avoidPointer" }
      Check { option:"avoidNotices" }
      Link { page:"zones" }
    }
  }
  Component {
    id: zonesPage
    Column {
      Note { text: pages.panel.t("zoneHint") }
      Repeater {
        model: pages.opts.zones
        Action {
          required property int index
          required property var modelData
          width: parent.width; alignLeft: true
          icon: "󰅖"
          text: pages.panel.t("zone")+" "+(index+1)+"   "+modelData.w+"% × "+modelData.h+"%"
          tip: pages.panel.t("remove")
          onClicked: pages.panel.set("zones",pages.opts.zones.filter((z,i) => i !== index))
          onActiveFocusChanged: pages.panel.follow(this)
        }
      }
    }
  }
  Component {
    id: profilePage
    Column {
      Note { text: pages.panel.t("inherited") }
      Pick { option:"preference"; visible:pages.panel.scope === "profiles" }
      Pick { option:"preferred"; visible:pages.panel.scope === "profiles" && ["force","warn"].includes(pages.opts.preference) }
      Pick { option:"languageSound"; visible:pages.panel.scope === "languages" }
      Check { option:"miniEnabled" }
      Check { option:"miniReplace"; visible:pages.opts.miniEnabled }
      Check { option:"hideOnType" }
      Pick { option:"typingEffect"; visible:pages.opts.hideOnType }
      Pick { option:"typingTrigger"; visible:pages.opts.hideOnType }
      Pick { option:"letters" }
      Check { option:"progress" }
      Pick { option:"progressStyle"; visible:pages.opts.progress }
      Check { option:"hidden" }
      Pick { option:"style" }
      Pick { option:"material" }
      Range { option:"size"; step: 5; unit:"%" }
      Pick { option:"placement" }
      Pick { option:"position"; visible: pages.opts.placement !== "free" }
      Coordinates {}
      AnchorOptions {}
      Range { option:"marginX"; unit:"px"; visible: pages.opts.placement !== "free" && /left$|right$/.test(pages.opts.position) }
      Range { option:"marginY"; unit:"px"; visible: pages.opts.placement !== "free" && /^top|^bottom/.test(pages.opts.position) }
      Range { option:"displayDuration"; step:50 }
      Check { option:"adaptiveTimer" }
      Pick { option:"motion"; title: pages.panel.t("panel.effect") }
      Check { option:"animationsEnabled" }
      Check { option:"capsLock" }
      Check { option:"numLock" }
      Range { option:"lockDuration"; step:50 }
    }
  }
  Component {
    id: palettePage
    Column {
      Check { option:"customLook" }
      Repeater {
        model: pages.opts.customLook ? Config.paints : []
        Field {
          required property string modelData
          required property int index
          panel: pages.panel; option: modelData; paint: true
          value: pages.opts[option] || "#"+[panel.color,panel.ink,panel.accent,panel.muted][index].toString().slice(-6)
          limit: 7; valid: s => /^#[0-9a-f]{6}$/i.test(s)
          onCommit: text => panel.set(option,text)
          onReset: panel.resetOption(option)
        }
      }
      Range { option:"opacity"; unit:"%"; visible: pages.opts.customLook }
      Range { option:"outlineWidth"; unit:"px"; visible: pages.opts.customLook }
      Check { option:"followSystemCorners" }
      Range { option:"cornerSize"; unit:"px"; visible: !pages.opts.followSystemCorners }
      Range { option:"paddingSize"; unit:"%" }
      Range { option:"textSize"; unit:"%" }
      Range { option:"iconSize"; unit:"%" }
      Link {
        page:"systemLook"; icon:"󰦛"
        activate: () => pages.panel.write({customLook:false,followSystemCorners:true,textSize:100,iconSize:100,paddingSize:100,material:"system"})
      }
    }
  }
  Component {
    id: layoutsPage
    Column {
      Flow {
        width: parent.width
        Repeater {
          model: pages.panel.labels
          Action {
            required property string modelData
            required property int index
            text: modelData
            selected: pages.panel.layoutCode === modelData
            onClicked: pages.panel.layoutCode = modelData
          }
        }
      }
      Repeater {
        model: ["aliases","titles","colors"]
        Field {
          required property string modelData
          required property int index
          panel: pages.panel; option: modelData
          value: pages.opts[option][panel.layoutCode] || ""
          placeholder: [panel.layoutCode,panel.controller.translations.t("lang."+panel.layoutCode,panel.layoutCode),panel.t("systemLanguage")][index]
          paint: index === 2
          limit: [5,32,7][index]
          valid: s => !s || (paint ? /^#[\da-f]{6}$/i.test(s) : index === 0 ? !/[<>\s]/.test(s) : !/[<>]/.test(s))
          onCommit: text => panel.mapValue(option,panel.layoutCode,text || undefined)
          onReset: panel.mapValue(option,panel.layoutCode,undefined)
        }
      }
      Note { text: pages.panel.t("glyphs") }
      IconChooser {
        panel: pages.panel; selectedIcon: pages.opts.glyphs[panel.layoutCode] || Config.icons[0]
        onChosen: icon => panel.mapValue("glyphs",panel.layoutCode,icon)
      }
      Link {
        page:"resetLayout"; icon:"󰦛"
        activate: () => {
          const changes = {}
          for (const k of ["aliases","titles","colors","glyphs"]) {
            changes[k] = Object.assign({},pages.opts[k])
            delete changes[k][pages.panel.layoutCode]
          }
          pages.panel.write(changes)
        }
      }
    }
  }
  Component {
    id: devicesPage
    Column {
      Check { option:"scrollLock" }
      Check { option:"insertMode" }
      Check { option:"keyboardConnected" }
      Check { option:"keyboardDisconnected" }
      Check { option:"keyboardBattery" }
      Check { option:"mouseBattery" }
      Range { option:"batteryThreshold"; unit:"%"; visible: pages.opts.keyboardBattery || pages.opts.mouseBattery }
      Note { text: pages.panel.t("deviceHint") }
    }
  }
  Component {
    id: soundsPage
    Column {
      Check { option:"soundEnabled" }
      Range { option:"volume"; unit:"%" }
      Pick { option:"layoutSound"; playable:true }
      Pick { option:"capsSound"; playable:true }
      Pick { option:"numSound"; playable:true }
      Check { option:"differentOff" }
      Pick { option:"offSound"; playable:true; visible:pages.opts.differentOff }
      Field {
        panel: pages.panel
        option:"customSound"; limit:76
        value: pages.opts.customSound
        valid: s => /^[^<>\/\\\x00-\x1f]{1,72}\.wav$/i.test(s)
        onCommit: text => panel.set(option,text)
        onReset: panel.resetOption(option)
      }
      Note { text:"~/.config/omarchy/osd.language_nt.sounds/" }
    }
  }
  Component {
    id: tuningPage
    Column {
      Link { page:"replay"; icon:"󰐊"; selected:true; activate: () => pages.panel.replay() }
      Action {
        objectName: "slow"
        width: parent.width; alignLeft: true
        icon: pages.panel.slow ? "󰄬" : "󰄱"
        text: pages.panel.t("slow")
        onClicked: pages.panel.slow = !pages.panel.slow
      }
      Pick { option:"enterEffect" }
      Pick { option:"motion"; title: pages.panel.t("panel.effect") }
      Pick { option:"exitEffect" }
      Pick { option:"letters" }
      Check { option:"progress" }
      Pick { option:"progressStyle"; visible:pages.opts.progress }
      Pick { option:"direction" }
      Range { option:"zoom"; unit:"%" }
      Range { option:"travel"; unit:"px" }
      Pick { option:"easing" }
      Canvas {
        width: parent.width; height: Style.space(90)
        property var points: Config.curve(pages.opts)
        property color ink: pages.panel.accent
        onInkChanged: requestPaint()
        onPointsChanged: requestPaint()
        onPaint: {
          const c = getContext("2d"), w = width-24, h = height-16
          c.reset()
          c.strokeStyle = ink
          c.lineWidth = 2
          c.beginPath()
          c.moveTo(12,8+h)
          c.bezierCurveTo(12+w*points[0],8+h*(1-points[1]),12+w*points[2],8+h*(1-points[3]),12+w,8)
          c.stroke()
        }
      }
      Repeater {
        model: pages.opts.easing === "bezier" ? ["x1","y1","x2","y2"] : []
        Range { required property string modelData; option:modelData; unit:"%" }
      }
    }
  }
  Component {
    id:barPage
    Column {
      Check { option:"barStock" }
      Column {
        width:parent.width; visible:!pages.opts.barStock
        Pick { option:"barStyle" }
        Range { option:"barSize"; unit:"%" }
        Range { option:"barIconSize"; unit:"%"; visible:pages.opts.barStyle === "symbol" }
        Check { option:"barAnimate" }
        Check { option:"barCaps" }
        Check { option:"barNum" }
        Check { option:"barSingle" }
        Pick { option:"barLeft" }
        Pick { option:"barRight" }
        Pick { option:"barWheel" }
        Check { option:"barColors" }
        Repeater {
          model:pages.opts.barColors ? pages.panel.labels : []
          Field {
            required property string modelData
            panel:pages.panel; option:"barTints"; title:panel.t(option)+" · "+modelData
            value:pages.opts.barTints[modelData] || ""; limit:7; paint:true
            valid:s => !s || /^#[\da-f]{6}$/i.test(s)
            onCommit:text => panel.mapValue(option,modelData,text || undefined)
            onReset:panel.mapValue(option,modelData,undefined)
          }
        }
      }
    }
  }
  Component {
    id:miniPage
    Column {
      Check { option:"miniEnabled"; hint:pages.panel.t("caretHint") }
      Plugin.MiniTag { anchors.horizontalCenter:parent.horizontalCenter; options:pages.opts; code:pages.panel.labels[0] }
      Pick { option:"miniStyle" }
      Range { option:"miniSize"; unit:"%" }
      Range { option:"miniGap"; unit:"px" }
      Range { option:"miniOpacity"; unit:"%" }
      Check { option:"miniReplace" }
      Check { option:"miniHide" }
      Check { option:"miniTyping"; requiresKey:pages.opts.miniHide ? "miniHide" : "hideOnType"; requiresOff:true }
      Conflict {}
    }
  }
  Component {
    id:streamPage
    Column {
      Check { option:"streaming" }
      Check { option:"autoRecord" }
      Pick { option:"streamMode" }
      Pick { option:"recordingStyle"; visible:pages.opts.streamMode === "streamStyle" }
      Check { option:"streamMute" }
      Note { text:pages.panel.t("recordHint") }
    }
  }
  Component {
    id:designerPage
    Column {
      Check { option:"designer" }
      Note { text:pages.panel.t("parts") }
      Parts { panel:pages.panel }
      Pick { option:"shape" }
      Pick { option:"alignment" }
      Range { option:"elementGap"; unit:"px" }
      Repeater {
        model:pages.opts.parts
        Range { required property string modelData; option:modelData+"Scale"; unit:"%" }
      }
    }
  }
  Component {
    id:toolsPage
    Column {
      Link { page:"wizard" }
      Link { page:"diagnostics" }
      Check { option:"convertEnabled" }
      Link { page:"convert"; visible:pages.opts.convertEnabled }
      Check { option:"historyEnabled" }
      Link { page:"history" }
      Check { option:"statistics" }
      Link { page:"stats" }
      Link { page:"favorites" }
    }
  }
  Component {
    id:favoritesPage
    Column {
      Link { page:"search"; icon:"󰍉"; activate:() => pages.panel.search() }
      Note { text:pages.panel.t("starHint") }
      Repeater {
        model:pages.panel.starred
        Link {
          required property var modelData
          page:modelData.key; icon:"󰓎"
          activate:() => pages.panel.locate(modelData.key,modelData.tab,modelData.page)
          onResetRequested:pages.panel.favorite(modelData)
        }
      }
    }
  }
  Component {
    id:comparePage
    Column {
      readonly property bool wizard:pages.panel.section === "wizard"
      Note { visible:parent.wizard; text:pages.panel.t("intro") }
      Row {
        width:parent.width; visible:!parent.wizard
        Repeater {
          model:2
          Column {
            required property int index
            width:parent.width/2
            Label { anchors.horizontalCenter:parent.horizontalCenter; text:pages.panel.t(parent.index ? "after" : "before") }
            Item {
              width:parent.width; height:Style.space(100)
              Plugin.LayoutIndicator {
                anchors.centerIn:parent
                options:parent.parent.index ? pages.opts : pages.panel.controller.options
                scale:Math.min(1,(parent.width-12)/width,(parent.height-12)/height)
                labels:pages.panel.labels; translations:pages.panel.controller.translations
              }
            }
          }
        }
      }
      Pick { option:"preset" }
      Pick { option:"style" }
      Pick { option:"material" }
      Range { option:"size"; unit:"%" }
      Range { option:"displayDuration"; step:50 }
      Pick { option:"placement" }
      Pick { option:"position" }
      Pick { option:"letters" }
      Row {
        width:parent.width
        Link { page:"apply"; selected:true; width:parent.width/2; activate:() => pages.panel.finish(true) }
        Link { page:parent.parent.wizard ? "skip" : "panel.cancel"; width:parent.width/2; activate:() => pages.panel.finish(false) }
      }
    }
  }
  Component { id:consolePage; Tools { panel:pages.panel } }
  Component { id:galleryPage; Gallery { panel:pages.panel } }
  Component { id:convertPage; Convert { panel:pages.panel } }
}
