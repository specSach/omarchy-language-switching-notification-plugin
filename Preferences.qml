import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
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
  readonly property bool saving: save.running || editing
  property string notice: ""
  property var past: []
  property var journal: []
  property bool introduced: false
  property string diskText: ""
  readonly property string statePath: directory.endsWith("/omarchy/") ? Commons.Color.stateHome + "/omarchy/" : directory
  FileView {
    id: archive
    path: store.statePath + "osd.language_nt.history.json"
    blockAllReads: true
    atomicWrites: true
    printErrors: false
    onSaveFailed: store.problem = "history I/O"
  }
  property var lastPage: null
  function persist() { archive.setText(JSON.stringify({introduced,journal,lastPage})) }
  function savePage(page) {
    if (JSON.stringify(page) === JSON.stringify(lastPage)) return
    lastPage = page
    persist()
  }
  function beforeMigration() {
    if (diskText && !migration.text()) migration.setText(diskText)
  }
  FileView {
    id:migration
    path:store.directory+"osd.language_nt.before-v3.json"
    preload:false
    blockAllReads:true
    atomicWrites:true
    printErrors:false
    onSaveFailed:store.problem = "backup I/O"
  }
  function welcomeDone() { introduced = true; persist() }
  function clearJournal() { journal = []; persist() }
  function checkpoint(text) {
    if (!text || values.historyEnabled === false) return
    const old = Config.validate(Config.parse(text))
    // Browsing the two modes alone should not evict real edits from the journal.
    const previous = Object.assign({},old.values,{settingsMode:undefined})
    if (old.errors.length || JSON.stringify(previous) === JSON.stringify(Object.assign({},values,{settingsMode:undefined}))) return
    journal = [{time:Date.now(),data:old.values}].concat(journal.slice(0,19))
    persist()
  }
  property var future: []
  property bool grouping: false
  property var groupStart: null
  function begin() { if (!grouping) { groupStart = values; grouping = true } }
  function end() {
    if (!grouping) return
    grouping = false
    remember(groupStart, values)
    groupStart = null
  }
  function remember(before, after) {
    if (JSON.stringify(before) === JSON.stringify(after)) return
    past = past.slice(-29).concat([before])
    future = []
  }
  function history(redo) {
    end()
    const sourceStack = redo ? future : past
    if (!sourceStack.length || invalidFile) return
    const old = values
    // Undo edits, not navigation. A mode change also leaves redo intact.
    const target = Object.assign({},sourceStack[sourceStack.length-1])
    if (old.settingsMode) target.settingsMode = old.settingsMode
    else delete target.settingsMode
    if (!apply(target, false, true)) return
    if (redo) { future = future.slice(0,-1); past = past.concat([old]) }
    else { past = past.slice(0,-1); future = future.concat([old]) }
  }
  function chooseMode(mode) {
    end()
    if (mode === (values.settingsMode || Config.choices.settingsMode[0])) return true
    return apply(Object.assign({},values,{settingsMode:mode}),false,true)
  }

  function read() {
    if (editing || save.running) return
    diskText = source.text
    const result = Config.validate(Config.parse(source.text))
    invalidFile = result.errors.length > 0
    problem = result.errors.join(", ")
    if (!invalidFile && JSON.stringify(values) !== JSON.stringify(result.values)) {
      past = []; future = []; values = result.values
    }
  }
  function apply(data, replace, restoring) {
    if (invalidFile && !replace) return false
    const result = Config.validate(data)
    if (result.errors.length || JSON.stringify(result.values, null, 2).length > 65535) {
      problem = result.errors.join(", ") || "size"
      return false
    }
    problem = ""
    notice = ""
    invalidFile = false
    if (!restoring && !grouping) remember(values, result.values)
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
    // FileView skips identical writes without emitting saved(). Compare with
    // the file on disk, including edits made outside this process.
    const text = JSON.stringify(values, null, 2) + "\n"
    writer.reload()
    if (writer.text() === text) { editing = false; return }
    if (writer.text() !== diskText) {
      source.reread()
      read()
      problem = "JSON: external edit"
      return
    }
    checkpoint(diskText)
    diskText = text
    editing = true
    writer.setText(text)
  }
  function exportConfig() {
    notice = ""
    const text = JSON.stringify(values, null, 2) + "\n"
    exporter.reload()
    if (exporter.text() === text) { notice = "exported"; return }
    exporter.setText(text)
  }
  function importConfig() {
    importer.reload()
    const text = importer.text()
    if (!text || !apply(Config.parse(text), false)) { problem = problem || "JSON"; return false }
    notice = "imported"
    return true
  }
  readonly property string presetPath: directory + "osd.language_nt.preset.json"
  function exportPreset(name) {
    if (!Config.has(values.userPresets || {}, name)) return
    const text = JSON.stringify({userPresets:{[name]:values.userPresets[name]}}, null, 2) + "\n"
    notice = ""
    single.reload()
    if (single.text() === text) notice = "exported"
    else single.setText(text)
  }
  function importPreset() {
    single.reload()
    const parsed = Config.validate(Config.parse(single.text()))
    const entries = parsed.values.userPresets || {}
    if (parsed.errors.length || Object.keys(entries).length !== 1) { problem = "JSON"; return }
    const name = Object.keys(entries)[0]
    if (Config.has(values.userPresets || {},name)) { problem = name; return }
    if (update("userPresets", Object.assign({},values.userPresets,entries))) notice = "imported"
  }
  FileView {
    id: single
    path: store.presetPath
    blockAllReads: true
    preload: false
    atomicWrites: true
    printErrors: false
    onSaved: store.notice = "exported"
    onSaveFailed: store.problem = "I/O"
  }
  Component.onCompleted: {
    read()
    try {
      const raw = archive.text()
      const data = raw && raw.length < 1500000 ? JSON.parse(raw) : {}
      introduced = data.introduced === true
      if (values.rememberPage && Number.isInteger(data.lastPage?.tab) && data.lastPage.tab >= 0 && data.lastPage.tab <= 4
          && typeof data.lastPage.page === "string") lastPage = data.lastPage
      if (Array.isArray(data.journal)) journal = data.journal.slice(0,20).filter(entry =>
        Number.isFinite(entry?.time) && entry.time > 0 && entry.time <= Date.now() &&
        JSON.stringify(entry.data || {}).length < 65536 && !Config.validate(entry.data).errors.length)
    } catch (_) { problem = "history JSON" }
  }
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
    blockAllReads: true
    preload: false
    atomicWrites: true
    printErrors: false
    onSaved: { store.editing = false; source.reread() }
    onSaveFailed: { store.editing = false; store.problem = "I/O" }
  }
  FileView {
    id: exporter
    path: store.backup
    blockAllReads: true
    preload: false
    atomicWrites: true
    printErrors: false
    onSaved: store.notice = "exported"
    onSaveFailed: store.problem = "I/O"
  }
  FileView { id: importer; path: store.backup; blockAllReads: true; preload: false; printErrors: false }
}
