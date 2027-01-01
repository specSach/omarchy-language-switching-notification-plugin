import QtQuick
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons

BarWidget {
  id: widget
  moduleName: "osd.language_nt"
  readonly property var host: bar?.shell?.serviceFor?.(moduleName) || null
  readonly property var opts: host?.options
  onHostChanged: if (host?.automation) host.automation.widgetReady = true
  readonly property string code: host?.codes[host.index] || ""
  readonly property string name: opts?.titles[code] || host?.languageNames[host.index] || code
  readonly property string mode: opts?.barStyle || "standard"
  readonly property string locks: ((opts?.barCaps || mode === "withLocks") && host?.caps ? " ⇪" : "")
    + ((opts?.barNum || mode === "withLocks") && host?.num ? " 123" : "")
  readonly property string caption: !host || !opts || !code ? "" : mode === "fullName" ? name : mode === "allCodes"
    ? host.codes.map((v,i) => i === host.index ? "["+v+"]" : v).join(" ") : opts.aliases[code] || code
  readonly property color ink: opts?.barColors && (opts.barTints[code] || opts.colors[code])
    ? opts.barTints[code] || opts.colors[code] : (bar?.barForeground || Commons.Color.foreground)
  readonly property bool stock: !!opts?.barStock && stockLoader.status === Loader.Ready
  visible: stock ? !!stockLoader.item?.visible : !!host && !!opts && !!code &&
    (opts.barSingle || host.codes.length > 1 || (host.input.methods || []).length > 1 || !!host.engine)
  implicitWidth: stock ? stockLoader.item.implicitWidth : button.implicitWidth
  implicitHeight: stock ? stockLoader.item.implicitHeight : button.implicitHeight
  Loader {
    id: stockLoader
    active: !!widget.opts?.barStock
    source: "file://" + (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy") + "/shell/plugins/bar/widgets/KeyboardLayout.qml"
    onLoaded: item.bar = Qt.binding(() => widget.bar)
  }
  WidgetButton {
    id: button
    visible: !widget.stock
    anchors.fill: parent
    bar: widget.bar
    horizontalMargin: 6
    labelVisible: false
    hasVisualContent: true
    fixedWidth: widget.vertical ? widget.barSize : line.implicitWidth + Style.space(14)
    fixedHeight: widget.vertical ? line.implicitWidth + Style.space(14) : widget.barSize
    tooltipText: (widget.name + (widget.host?.caps ? " · Caps Lock" : "") + (widget.host?.num ? " · Num Lock" : "")).replace(/[<>]/g,"")
    onPressed: b => widget.host?.automation.perform(b === Qt.RightButton ? widget.opts.barRight : widget.opts.barLeft)
    onWheelMoved: delta => {
      if (!delta || !widget.opts || widget.opts.barWheel === "disabled") return
      widget.host.automation.perform((delta > 0) !== (widget.opts.barWheel === "reverse") ? "previous" : "next")
    }
    Item {
      anchors.centerIn: parent
      width: line.implicitWidth + Style.space(12)
      height: Math.min(widget.barSize, line.implicitHeight + Style.space(4))
      rotation: widget.vertical ? -90 : 0
      Rectangle {
        anchors.fill: parent
        visible: widget.mode === "capsule"
        color: Util.alpha(widget.ink,0.15)
        radius: Math.min(height/2,Style.cornerRadius)
      }
      Row {
        id: line
        anchors.centerIn: parent
        spacing: Style.space(5)
        Rectangle {
          visible: widget.mode === "dot"
          anchors.verticalCenter: parent.verticalCenter
          width: Style.space(7); height: width; radius: width/2
          color: widget.opts?.barTints[widget.code] || widget.opts?.colors[widget.code] || Commons.Color.accent
        }
        Text {
          visible: widget.mode === "symbol"
          anchors.verticalCenter: parent.verticalCenter
          text: widget.opts?.glyphs[widget.code] || "󰌌"
          textFormat: Text.PlainText
          font.family: Style.font.family
          font.pixelSize: Math.min(widget.barSize-2,Style.space(16)*(widget.opts?.barIconSize || 100)/100)
          color: widget.ink
        }
        Text {
          id: label
          anchors.verticalCenter: parent.verticalCenter
          text: widget.caption + widget.locks
          textFormat: Text.PlainText
          color: widget.ink
          width: Math.min(implicitWidth,Style.space(205))
          elide: Text.ElideRight
          font.family: Style.font.family
          font.pixelSize: Math.min(widget.barSize-2,Style.font.body*(widget.opts?.barSize || 100)/100)
          font.bold: widget.mode === "capsule"
          onTextChanged: if (widget.opts?.barAnimate && !Style.reduceMotion) pulse.restart()
          NumberAnimation { id: pulse; target: label; property:"opacity"; from:0.45; to:1; duration:Style.duration(140); easing.type:Easing.OutCubic }
        }
      }
    }
  }
}
