import QtQuick
import QtQuick.Controls as Controls
import qs.Commons
import "Copy.js" as Copy
import "Guide.js" as Guide
import "../Config.js" as Config

Controls.Popup {
  id: search
  required property var panel
  parent: panel
  width: Math.min(panel.width - Style.space(24),Style.space(485))
  height: Math.min(panel.height - Style.space(36),Style.space(380))
  x: (panel.width-width)/2
  y: (panel.height-height)/2
  modal: true
  focus: true
  padding: Style.space(12)
  readonly property var catalogs: panel.controller.translations.system
  WatchedFile { id: russian; path: search.visible ? search.catalogs.catalogPath("ru") : "" }
  readonly property var ru: catalogs.parseCatalog(russian.text)
  readonly property var pages: ["appearance","position","motion","indicators","behavior"]
  readonly property var index: [
    [0,"designer","designer parts shape alignment elementGap symbolScale codeScale locksScale titleScale"],
    [0,"quick",""],[0,"changed",""],[0,"recentChanges",""],[4,"profileList",""],
    [0,"interfacePage","settingsMode helpLevel density rightClick rememberPage hideAdvice"],
    [1,"cursor","hideOnType typingEffect typingTrigger checkInput"],
    [0,"gallery",""],[0,"compare",""],[0,"favorites",""],[0,"languages",""],[0,"wizard",""],
    [1,"","smartSide"],[2,"tuning","letters progressStyle"],[3,"","persistentCaps"],
    [3,"mini","miniEnabled miniStyle miniOpacity miniSize miniGap miniReplace miniHide miniTyping"],
    [4,"bar","barStock barStyle barSize barIconSize barCaps barNum barSingle barAnimate barColors barLeft barRight barWheel barTints"],
    [4,"tools","convertEnabled statistics historyEnabled"],[4,"history",""],[4,"stats",""],[4,"diagnostics",""],
    [4,"workspaces",""],[4,"","memory dndMode"],[4,"stream","streaming autoRecord streamMode streamMute recordingStyle"],
    [0,"","preset style material size uiLanguage showIcon showLabel showAllLayouts"],
    [0,"palette","customLook backgroundColor accentColor borderColor textColor opacity outlineWidth followSystemCorners cornerSize textSize iconSize paddingSize"],
    [0,"layouts","aliases colors titles glyphs"],[0,"presets","name presetImport"],
    [1,"","placement position move snap freeX freeY side pointerGap followPointer caretFallback activeMonitorOnly monitor marginX marginY"],
    [1,"avoidance","respectBar avoidDock avoidOsd avoidPointer avoidOverlaps avoidNotices"],[1,"zones",""],[1,"screens",""],
    [2,"","animationsEnabled motion displayDuration adaptiveSpeed adaptiveTimer combineLayout smoothResize animationIn animationOut animationSwitch rowMotion fadeNames progress"],
    [2,"tuning","enterEffect exitEffect direction easing x1 y1 x2 y2 zoom travel slow replay"],
    [3,"","capsLock numLock lockDuration combineLocks lockColors layoutLocks"],
    [3,"devices","scrollLock insertMode keyboardConnected keyboardDisconnected keyboardBattery mouseBattery batteryThreshold"],
    [3,"sounds","soundEnabled volume layoutSound capsSound numSound differentOff offSound customSound"],
    [4,"","smart fullscreen games showOnStartup"],[4,"apps","appId"],[4,"themes",""],[4,"news",""],[4,"about","updates autoCheck diagnose"]
  ]
  function results(query) {
    const matches = []
    const seen = new Set()
    const needle = query.trim().toLowerCase()
    for (const [tab,page,keys] of index) {
      for (const key of [page || pages[tab]].concat(keys.split(" ").filter(Boolean))) {
        if (seen.has(key)) continue
        seen.add(key)
        const words = [key,panel.t(key),Copy.get(key,"en"),Copy.get(key,"ru"),ru[key],ru["panel."+key],
          catalogs.englishStrings[key],catalogs.englishStrings["panel."+key]]
        if (key === "style") words.push(Config.styles.join(" "),"floating text edge cursor tag keyboard mini")
        const score = Guide.rank(needle,key,words)
        if (score > 0) matches.push({key,tab,page,score})
      }
    }
    return matches.sort((a,b) => b.score-a.score)
  }
  function choose(i) {
    const hit = list.model[i]
    if (!hit) return
    close()
    panel.locate(hit.key,hit.tab,hit.page)
  }
  onOpened: { input.text = ""; input.forceActiveFocus() }
  background: Rectangle { radius: Style.cornerRadius; color: search.panel.color; border.color: search.panel.accent }
  contentItem: Column {
    TextInput {
      id: input
      width: parent.width; height: Style.space(42)
      color: search.panel.ink
      font.family: Style.font.family; font.pixelSize: Style.font.title
      verticalAlignment: Text.AlignVCenter
      maximumLength: 80
      focus: true; clip: true
      Accessible.name: search.panel.t("search")
      onTextChanged: list.currentIndex = 0
      Keys.onDownPressed: list.incrementCurrentIndex()
      Keys.onUpPressed: list.decrementCurrentIndex()
      Keys.onReturnPressed: search.choose(list.currentIndex)
      Keys.onEnterPressed: search.choose(list.currentIndex)
      Label { anchors.fill: parent; visible: !input.text; text: search.panel.t("query"); color: search.panel.muted }
    }
    ListView {
      id: list
      width: parent.width; height: parent.height-input.height
      clip: true
      highlightMoveDuration: Style.duration(80)
      model: search.visible ? search.results(input.text) : []
      Label { visible: list.count === 0; text: search.panel.t("noResults") }
      delegate: Action {
        required property int index
        required property var modelData
        width: list.width
        selected: ListView.isCurrentItem
        activeFocusOnTab: false
        Accessible.name: title.text
        Label {
          id: title
          x: Style.space(10); width: parent.width-2*x-height; height: parent.height
          text: search.panel.t(parent.modelData.key)
        }
        Action {
          width: height; anchors.right: parent.right
          icon: search.panel.opts.favorites.includes(parent.modelData.key) ? "󰓎" : "󰓏"
          tip: search.panel.t("favorites")
          onClicked: search.panel.favorite(parent.modelData)
        }
        onClicked: search.choose(index)
      }
    }
  }
}
