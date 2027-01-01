import QtQuick
import Quickshell.Io
import Quickshell.Hyprland

Item {
  id: session
  required property var host
  property string value: ""
  property string preview: ""
  property bool editable: false
  property bool changed: false
  property bool problem: false
  property bool waiting: false
  readonly property bool active: worker.running
  readonly property var layouts: [...new Set((host.layout || "us,ru").split(",").concat(["us","ru"]))]
  function start(capture) {
    if (active || host.locked || !host.options.convertEnabled) return
    const pid = capture ? Hyprland.activeToplevel?.lastIpcObject?.pid || 0 : 0
    const helper = decodeURIComponent(Qt.resolvedUrl("helpers/convert.py").toString().replace(/^file:\/\//,""))
    worker.command = ["python3","-I",helper,String(pid)]
    waiting = true
    worker.running = true
  }
  function send(action,from,to,text) {
    if (!active || waiting || host.locked) return
    waiting = true
    worker.write(JSON.stringify({action,from,to,value:text || ""})+"\n")
  }
  function clear() {
    worker.running = false
    value = preview = ""
    editable = changed = problem = waiting = false
  }
  Timer { interval:3500; running:session.waiting; onTriggered:{ session.clear(); session.problem = true; session.open() } }
  function open() {
    if (host.locked || host.initialSection !== "convert") return
    host.settingsOpen = true
  }
  Process {
    id:worker
    stdinEnabled:true
    stdout:SplitParser {
      onRead:line => {
        if (!worker.running || session.host.locked) return
        const data = JSON.parse(line)
        session.waiting = false
        session.problem = !!data.error
        if (typeof data.value === "string") {
          session.editable = !!data.editable
          session.changed = !!data.changed
          session.value = data.value
        }
        session.preview = data.preview || ""
        session.open()
      }
    }
  }
}
