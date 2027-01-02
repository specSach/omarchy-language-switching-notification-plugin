import QtQuick
import Quickshell.Io

Item {
  id: session
  required property var host
  property string value: ""
  property string preview: ""
  property bool stale: false
  property bool problem: false
  property bool waiting: false
  readonly property bool active: worker.running
  readonly property var layouts: [...new Set((host.layout || "us,ru").split(",").concat(["us","ru"]))]
  function start(capture) {
    if (active || host.locked || !host.options.convertEnabled) return
    const pid = capture ? host.automation.window?.pid || 0 : 0
    const helper = decodeURIComponent(Qt.resolvedUrl("helpers/convert.py").toString().replace(/^file:\/\//,""))
    worker.command = ["python3","-I",helper,String(pid)]
    waiting = true
    worker.running = true
  }
  function invalidate() {
    preview = ""
    stale = waiting
    problem = false
  }
  function convert(from,to,text) {
    if (!active || waiting || host.locked) return
    invalidate()
    waiting = true
    worker.write(JSON.stringify({action:"preview",from,to,value:text})+"\n")
  }
  function clear() {
    worker.running = false
    value = preview = ""
    stale = problem = waiting = false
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
        if (typeof data.value === "string") session.value = data.value
        if (!session.stale) {
          session.problem = !!data.error
          session.preview = data.preview || ""
        }
        session.open()
      }
    }
  }
}
