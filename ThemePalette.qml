import QtQuick
import qs.Commons
import qs.Commons as Commons

QtObject {
  id: palette
  property bool animate: true
  property string material: "system"
  property string custom: ""
  property bool warning: false
  property bool inactive: false
  readonly property color original: Commons.Color.popups.background
  readonly property color target: warning ? Commons.Color.warning : inactive ? Commons.Color.muted
    : custom || Commons.Color.accent
  property color paper: material === "solid" ? Util.alpha(original, 1)
    : material === "glass" ? Util.alpha(original, 0.84)
    : material === "soft" ? Util.mix(original, target, 0.13)
    : material === "accent" ? target : original
  property color ink: Commons.Color.popups.text
  property color accent: material === "accent" ? original : target
  property color outline: Commons.Color.popups.border

  function contrast(a, b) {
    const x = Util.luminance(a) + 0.05, y = Util.luminance(b) + 0.05
    return Math.max(x, y) / Math.min(x, y)
  }
  function readable(base, preferred) {
    if (contrast(base, preferred) >= 4.5) return preferred
    return Util.luminance(base) > 0.179 ? Qt.color("black") : Qt.color("white")
  }
  readonly property color text: readable(paper, material === "accent" ? original : ink)
  readonly property color track: Util.mix(paper, text, 0.085)
  readonly property color idle: readable(track, Util.mix(track, text, 0.8))
  readonly property color highlight: contrast(track, accent) >= 2 ? accent : Util.mix(accent, text, 0.65)
  readonly property color selected: readable(highlight, paper)
  component Tint: ColorAnimation {
    duration: palette.animate ? Style.duration(225) : 0
    easing.type: Easing.OutCubic
  }
  Behavior on paper { Tint {} }
  Behavior on ink { Tint {} }
  Behavior on accent { Tint {} }
  Behavior on outline { Tint {} }
}
