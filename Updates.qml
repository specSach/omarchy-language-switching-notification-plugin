import QtQuick
import Quickshell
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
  property string operation: ""
  property string installed: ""
  property string ticket: ""
  property string rollbackTarget: ""
  function rollback() {
    if (busy || installed || host.locked || host.preferences.invalidFile || host.preferences.saving) return
    rollbackTarget = Releases.releases[1].version
    operation = "installing"
    problem = ""
    ticket = String(Date.now())
    Quickshell.execDetached(["python3","-I",helper,"rollback",Releases.current,rollbackTarget,ticket])
  }
  readonly property bool unread: seen !== Releases.current
  readonly property bool available: !installed && Releases.newer(latest, Releases.current)
  readonly property bool busy: !!operation
  FileView {
    id: state
    path: Commons.Color.stateHome + "/omarchy/osd.language_nt.updates.json"
    blockAllReads: true
    atomicWrites: true
    printErrors: false
  }
  FileView {
    id: result
    path: updates.ticket ? Quickshell.env("XDG_RUNTIME_DIR") + "/osd.language_nt.update.json" : ""
    blockAllReads: true
    printErrors: false
  }
  FileView {
    id: manifest
    path: updates.helper.replace(/helpers\/update\.py$/,"manifest.json")
    blockAllReads: true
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
      if (available && typeof saved.ticket === "string" && /^\d{13}$/.test(saved.ticket)) {
        ticket = saved.ticket
        operation = "installing"
      }
    } catch (_) {}
  }
  function persist() {
    state.setText(JSON.stringify({seen,latest,checked,attempted,problem,ticket}))
  }
  function markRead() {
    if (!unread) return
    seen = Releases.current
    persist()
  }
  function opened() {
    if (busy) return
    // The local plugin watcher can reload the service with cached QML.
    manifest.reload()
    try {
      const disk = JSON.parse(manifest.text()).version
      installed = Releases.newer(disk,Releases.current) ? disk : ""
    } catch (_) {}
    if (host.options.autoCheck && Releases.due(attempted,Date.now())) start(false)
  }
  function start(install) {
    if (busy || installed || host.locked || !host.settingsOpen) return
    if (install && (!available || host.preferences.invalidFile || host.preferences.saving)) return
    operation = install ? "installing" : "checking"
    problem = ""
    if (install) {
      ticket = String(Date.now())
      persist()
      Quickshell.execDetached(["python3","-I",helper,"install",Releases.current,latest,ticket])
    } else {
      attempted = Date.now()
      persist()
      worker.running = true
    }
  }
  function complete(text) {
    if (!busy) return
    let reply
    try { reply = JSON.parse(text) } catch (_) {}
    if (ticket && reply?.ticket !== ticket) {
      const age = Date.now() - Number(ticket)
      if (age >= 0 && age < 120000) return
      reply = null
    }
    if (operation === "checking" && Releases.valid(reply?.latest)) {
      latest = reply.latest
      checked = Date.now()
    } else if (operation === "installing" && reply?.installed === (rollbackTarget || latest)) installed = reply.installed
    else problem = reply?.error || "updateFailed"
    ticket = ""
    rollbackTarget = ""
    operation = ""
    persist()
  }
  Process {
    id: worker
    command: ["python3","-I",updates.helper,"check"]
    stdout: StdioCollector { id: output; waitForEnd: true }
    onExited: (code,status) => {
      if (updates.operation === "checking") updates.complete(code === 0 ? output.text : "")
    }
  }
  Timer {
    interval: 12000
    running: updates.operation === "checking"
    onTriggered: { worker.running = false; updates.complete("") }
  }
  Timer {
    interval: 400
    running: updates.operation === "installing"
    repeat: true
    onTriggered: { result.reload(); updates.complete(result.text()) }
  }
  function restart() {
    if (!installed || host.locked || host.preferences.saving) return
    host.settingsOpen = false
    Quickshell.execDetached(["omarchy","restart","shell"])
  }
}
