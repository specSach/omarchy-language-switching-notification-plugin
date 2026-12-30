import QtQuick
import Quickshell.Io
import qs.Commons
import "Config.js" as Config

Item {
  id: store
  required property string directory
  readonly property string path: directory + "osd.language_nt.json"
  readonly property string backup: directory + "osd.language_nt.export.json"
  property var values: ({})
  property string problem: ""
  property bool invalidFile: false
  property bool editing: false
  property string notice: ""

  function read() {
    if (editing || save.running) return
    const result = Config.validate(Config.parse(source.text))
    invalidFile = result.errors.length > 0
    problem = result.errors.join(", ")
    if (!invalidFile) values = result.values
  }
  function apply(data, replace) {
    if (invalidFile && !replace) return false
    const result = Config.validate(data)
    if (result.errors.length || JSON.stringify(result.values, null, 2).length > 65535) {
      problem = result.errors.join(", ") || "size"
      return false
    }
    problem = ""
    notice = ""
    invalidFile = false
    values = result.values
    save.restart()
    return true
  }
  function update(key, value) {
    const next = Object.assign({}, values)
    if (value === undefined) delete next[key]
    else next[key] = value
    return apply(next, false)
  }
  function flush() {
    if (!save.running) return
    save.stop()
    write()
  }
  function write() {
    editing = true
    writer.setText(JSON.stringify(values, null, 2) + "\n")
  }
  function exportConfig() {
    exporter.setText(JSON.stringify(values, null, 2) + "\n")
  }
  function importConfig() {
    importer.reload()
    const text = importer.text()
    if (!text || !apply(Config.parse(text), false)) { problem = problem || "JSON"; return }
    notice = "imported"
  }
  Component.onCompleted: read()
  Component.onDestruction: if (save.running) flush()
  WatchedFile { id: source; path: store.path; onTextChanged: store.read() }
  Timer {
    id: save
    interval: 180
    onTriggered: store.write()
  }
  FileView {
    id: writer
    path: store.path
    preload: false
    atomicWrites: true
    printErrors: false
    onSaved: { store.editing = false; source.reread() }
    onSaveFailed: { store.editing = false; store.problem = "I/O" }
  }
  FileView {
    id: exporter
    path: store.backup
    preload: false
    atomicWrites: true
    printErrors: false
    onSaved: store.notice = "exported"
    onSaveFailed: store.problem = "I/O"
  }
  FileView { id: importer; path: store.backup; blockAllReads: true; preload: false; printErrors: false }
}
