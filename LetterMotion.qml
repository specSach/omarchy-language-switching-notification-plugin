import QtQuick
import QtQuick.Effects

Item {
  id: motion
  required property string value
  required property string effect
  required property int duration
  property string previous: ""
  property real phase: 1
  property bool ready: false
  Component.onCompleted: ready = true
  onValueChanged: {
    transition.stop()
    phase = 1
    if (ready && duration > 0 && effect !== "none" && value) transition.restart()
  }
  onDurationChanged: if (!duration) { transition.stop(); phase = 1 }
  NumberAnimation {
    id:transition; target:motion; property:"phase"; from:0; to:1
    duration: motion.duration; easing.type:Easing.OutCubic
  }
  scale: effect === "morph" ? 0.95+0.05*phase : 1
  opacity: phase < 1 ? 0.35+0.65*phase : 1
  layer.enabled: effect === "blur" && phase < 1
  layer.effect: MultiEffect { blurEnabled: true; blur: (1-motion.phase)*0.7; blurMax: 10 }
  transform: [
    Rotation { origin.x: motion.width/2; origin.y: motion.height/2; axis.x:1; axis.y:0; axis.z:0
      angle: motion.effect === "flip" ? 86*(1-motion.phase) : 0 },
    Scale { origin.x:motion.width/2; origin.y:motion.height/2
      xScale: motion.effect === "morph" ? 1+0.32*(1-motion.phase) : 1
      yScale: motion.effect === "morph" ? 0.64+0.36*motion.phase : 1 }
  ]
}
