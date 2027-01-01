import QtQuick
import QtQuick.Window
import qs.Commons
import qs.Commons as Commons
import "." as Local
import "Config.js" as Config

Item {
  id: card
  required property var options
  required property var labels
  required property int selection
  required property var translations
  required property var languageNames
  required property var tones
  property string mode: options.style
  property bool expanded: false
  property bool animate: true
  property bool caps: false
  property bool num: false
  property int streak: 1
  readonly property bool tiny: mode === "micro"
  readonly property bool full: mode === "typography" || mode === "split" || mode === "status"
  readonly property bool special: ["dot","status","keycap","terminal"].includes(mode)
  readonly property bool compact: tiny || full || !options.showAllLayouts || labels.length > options.maxVisibleLayouts
    || (mode === "dynamic" && !expanded) || options.motion === "roll"
  readonly property bool moving: animate && options.animationsEnabled && !Style.reduceMotion
  readonly property int speed: moving ? Style.duration(Config.timing(options,mode,streak).switchMs) : 0
  readonly property int body: Math.round(Style.font.body * options.size * options.textSize / 10000)
  function unit(n) { return Style.space(n * options.size / 100) }
  readonly property int gap: unit(10)
  readonly property int rounding: options.followSystemCorners ? Style.cornerRadius : unit(options.cornerSize)
  readonly property var names: labels.map(code => Object.prototype.hasOwnProperty.call(options.aliases, code) ? options.aliases[code] : code)
  readonly property bool rtl: translations.rtl
  readonly property bool capsBadge: options.layoutLocks && caps && options.capsLock
  readonly property bool numBadge: options.layoutLocks && num && options.numLock
  readonly property bool icon: !tiny && !full && !special && options.showIcon
  readonly property int iconWidth: Math.max(unit(24), Math.round(body * 1.65)) * options.iconSize/100
  readonly property string title: full ? languageNames[selection] || "" : mode === "classic" && options.showLabel ? translations.t("layout") : ""
  // Measure the whole set once per font, scale or locale change. Selection
  // never resizes the text box, even halfway through a reversed transition.
  readonly property int nameWidth: full ? Math.ceil(languageNames.reduce((w, s) => Math.max(w, metrics.advanceWidth(s)), 0)) + 2 : 0
  readonly property int titleSpace: full ? nameWidth + gap : title ? Math.ceil(metrics.advanceWidth(title)) + gap + 2 : 0
  property real badgeSpace: (Number(capsBadge) + Number(numBadge)) * (unit(24) + gap)
  property real iconSpace: icon ? iconWidth + gap : 0
  component Morph: NumberAnimation { duration: card.speed; easing.type: Easing.OutCubic }
  Behavior on badgeSpace { Morph {} }
  Behavior on iconSpace { Morph {} }
  implicitWidth: Math.ceil(track.width + iconSpace + titleSpace + badgeSpace)
  implicitHeight: Math.max(track.height, icon ? iconWidth : 0)
  readonly property int targetWidth: track.targetWidth + (icon ? iconWidth + gap : 0) + titleSpace
    + (Number(capsBadge) + Number(numBadge)) * (unit(24) + gap)
  FontMetrics {
    id: metrics
    font.family: Style.font.family
    font.pixelSize: card.body
  }
  component Label: Text {
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    font.family: Style.font.family
    font.pixelSize: card.body
    color: tones.text
    horizontalAlignment: Text.AlignHCenter
    elide: Text.ElideRight
  }
  // Keep the keyboard sequence in XKB order in both writing directions.
  function start(offset, length) {
    const reverse = rtl !== full
    const ratio = Screen.devicePixelRatio || 1
    const x = reverse ? width - offset - length : offset
    return Math.round(x * ratio) / ratio
  }
  Label {
    x: card.start(0, width)
    width: Math.max(0, card.iconSpace - card.gap)
    text: card.options.glyphs[card.labels[card.selection]] || "󰌌"
    font.pixelSize: Math.round(card.body * 1.4 * card.options.iconSize / 100)
  }
  component Title: Label {
    x: card.start(card.iconSpace, width)
    width: Math.max(0, card.titleSpace - card.gap)
    elide: Text.ElideNone
  }
  // Reversing EN → RU → EN reuses the same two labels and their opacities.
  property bool front: true
  property real blend: front ? 1 : 0
  Behavior on blend {
    NumberAnimation { duration: card.options.fadeNames ? Math.min(card.speed, Style.duration(130)) : 0; easing.type: Easing.OutCubic }
  }
  Title { id: first; opacity: card.blend; objectName: "titleA" }
  Title { id: second; opacity: 1 - card.blend; objectName: "titleB" }
  property bool ready: false
  function updateTitle() {
    if (!full || !moving || !options.fadeNames || !speed) {
      first.text = title
      second.text = title
    } else if ((front ? first : second).text !== title) {
      const next = front ? second : first
      next.text = title
      front = !front
    }
  }
  Component.onCompleted: { ready = true; updateTitle() }
  onTitleChanged: if (ready) updateTitle()
  Local.PillTrack {
    id: track
    mode: card.mode
    curve: Config.curve(card.options)
    x: card.start(card.iconSpace + card.titleSpace, width)
    anchors.verticalCenter: parent.verticalCenter
    names: card.names
    current: card.selection
    tones: card.tones
    compact: card.compact || card.options.letters !== "none"
    letters:card.options.letters
    motion: card.options.motion
    duration: card.speed
    rounding: card.rounding
    fontSize: card.full ? Math.round(card.body * 1.23) : card.body
    cellHeight: Math.max(card.unit(27), fontSize + card.unit(10))
    inset: card.unit(3)
    Behavior on cellHeight { Morph {} }
  }
  Repeater {
    model: 2
    Label {
      required property int index
      visible: index === 0 ? card.capsBadge : card.numBadge
      x: card.start(card.iconSpace + card.titleSpace + track.width + card.gap
        + (index && card.capsBadge ? width + card.gap : 0), width)
      width: card.unit(24)
      text: index === 0 ? "󰘲" : "󰎠"
      color: tones.readable(tones.paper, index === 0 && card.options.lockColors ? Commons.Color.warning : Commons.Color.accent)
      font.pixelSize: Math.round(card.body * 1.4)
    }
  }
}
