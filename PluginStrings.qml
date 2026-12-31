import QtQuick
import qs.Commons as Commons

// Keep the shell's live locale and its fallback chain available in System mode.
QtObject {
  id: root
  required property string preference
  readonly property string language: preference === "system" ? system.language : preference
  readonly property bool rtl: preference === "system" && Commons.I18n.rightToLeft
  readonly property Commons.Translations system: Commons.Translations { directory: Qt.resolvedUrl("i18n") }
  readonly property Commons.WatchedFile russian: Commons.WatchedFile {
    path: root.preference === "ru" && root.system.language !== "ru" ? root.system.catalogPath("ru") : ""
  }
  readonly property var catalog: preference === "system" || language === system.language ? system.strings
    : language === "ru" ? system.parseCatalog(russian.text) : system.englishStrings
  function t(key, fallback) {
    const text = catalog[key] || system.englishStrings[key]
    return typeof text === "string" && text ? text : fallback !== undefined ? fallback : key
  }
}
