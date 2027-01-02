import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import "Releases.js" as Releases

Item {
  id: updates
  required property var host
  readonly property string helper: decodeURIComponent(Qt.resolvedUrl("helpers/update.py").toString().replace(/^file:\/\//,""))
  property string seen: ""
  property string latest: ""
  property double checked: 0
  property double attempted: 0
  property string problem: ""
  readonly property bool unread: seen !== Releases.current
  readonly property bool available: Releases.newer(latest, Releases.current)
  property bool busy: false
  FileView {
    id: state
    path: Commons.Color.stateHome + "/omarchy/osd.language_nt.updates.json"
    blockAllReads: true
    atomicWrites: true
    printErrors: false
  }
  Component.onCompleted: {
    try {
      const saved = JSON.parse(state.text())
      if (Releases.valid(saved.seen)) seen = saved.seen
      if (Releases.valid(saved.latest)) latest = saved.latest
      if (Number.isFinite(saved.checked)) checked = saved.checked
      if (Number.isFinite(saved.attempted)) attempted = saved.attempted
      if (["offline","rateLimit","badRelease","updateFailed"].includes(saved.problem)) problem = saved.problem
    } catch (_) {}
  }
  function persist() {
    state.setText(JSON.stringify({seen,latest,checked,attempted,problem}))
  }
  function markRead() {
    if (!unread) return
    seen = Releases.current
    persist()
  }
  function opened() {
    if (host.options.autoCheck && Releases.due(attempted,Date.now())) check()
  }
  function check() {
    if (busy || worker.running || host.locked || !host.settingsOpen) return
    busy = true
    problem = ""
    attempted = Date.now()
    persist()
    worker.running = true
  }
  function complete(text) {
    if (!busy) return
    let reply
    try { reply = JSON.parse(text) } catch (_) {}
    if (Releases.valid(reply?.latest)) {
      latest = reply.latest
      checked = Date.now()
    } else problem = ["offline","rateLimit","badRelease"].includes(reply?.error) ? reply.error : "updateFailed"
    busy = false
    persist()
  }
  Process {
    id: worker
    command: ["python3","-I",updates.helper,"check"]
    stdout: StdioCollector { id: output; waitForEnd: true }
    onExited: code => updates.complete(code === 0 ? output.text : "")
  }
  Timer {
    interval: 12000
    running: updates.busy
    onTriggered: { worker.running = false; updates.complete("") }
  }
}
