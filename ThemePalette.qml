import QtQuick
import qs.Commons
import qs.Commons as Commons

QtObject {
  id: palette
  property bool animate: true
  property string material: "system"
  property string custom: ""
  required property var options
  readonly property bool manual: options.customLook
  readonly property color original: manual && options.backgroundColor ? options.backgroundColor : Commons.Color.popups.background
  readonly property color target: custom || (manual && options.accentColor) || Commons.Color.accent
  property color paper: manual ? Util.alpha(original, options.opacity / 100) : material === "solid" ? Util.alpha(original, 1)
    : material === "glass" ? Util.alpha(original, 0.84)
    : material === "soft" ? Util.mix(original, target, 0.13)
    : material === "accent" ? target : original
  property color ink: manual && options.textColor ? options.textColor : Commons.Color.popups.text
  property color accent: !manual && material === "accent" ? original : target
  property color outline: manual && options.borderColor ? options.borderColor : Commons.Color.popups.border

  function contrast(a, b) {
    const x = Util.luminance(a) + 0.05, y = Util.luminance(b) + 0.05
    return Math.max(x, y) / Math.min(x, y)
  }
  function readable(base, preferred) {
    if (contrast(base, preferred) >= 4.5) return preferred
    return Util.luminance(base) > 0.179 ? Qt.color("black") : Qt.color("white")
  }
  readonly property color text: readable(paper, !manual && material === "accent" ? original : ink)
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
