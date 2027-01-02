// Offline release notes: [category, Russian, English]. Dates are UTC.
const repo = "https://github.com/specSach/omarchy-language-switching-notification-plugin"
const releases = [
  {version:"3.2.2",date:"2027-01-02",notes:[
    ["fixed","Конвертер больше не изменяет текст в приложении. Проверь результат, скопируй и вставь его вручную.","The converter no longer edits the original document. Preview the result, then copy and paste it manually."],
    ["improved","При смене текста или раскладки старый результат скрывается. Длинный ввод больше не обрезается молча.","Changing the text or layouts clears the previous result. Overlong input is no longer silently truncated."]
  ]},
  {version:"3.2.1",date:"2027-01-02",notes:[
    ["improved","Установкой обновлений управляет Omarchy. В плагине остались проверка версии, история и инструкция.","Omarchy handles installation. The plugin shows version checks, release notes and update instructions."],
    ["improved","Автопроверка GitHub теперь включается по желанию. Явный выбор сохранён.","Automatic GitHub checks are opt-in. Existing explicit preferences are respected."],
    ["fixed","Плагин больше не пытается повторно включить виджет при запуске.","The plugin no longer tries to re-enable the widget on startup."]
  ]},
  {version:"3.2.0",date:"2027-01-01",notes:[
    ["added","Основной и расширенный режимы переключаются в шапке окна, как в Workspaces.","Switch between Simple and Advanced in the header, just like Workspaces."],
    ["added","В основном режиме доступны девять настроек, живой пример и отдельный сброс.","Simple has nine everyday controls, a live preview and a dedicated reset."],
    ["improved","В расширенном режиме восемь разделов с вкладками. Ctrl+F ищет параметры в обоих режимах.","Advanced has eight tabbed categories. Ctrl+F finds settings in both modes."],
    ["improved","Переключение режима сохраняет профили и не занимает шаг в истории отмены.","Switching modes preserves profiles and does not consume an undo step."]
  ]},
  {version:"3.1.0",date:"2027-01-01",notes:[
    ["added","Курсор и ввод: мгновенное скрытие, затухание или метка. Проверь результат в тестовом поле.","Cursor and typing: hide instantly, fade or shrink to a tag. Try it in the sample field."],
    ["added","Быстрые настройки, справка F1, поиск по смыслу и список изменённых значений.","Quick setup, F1 help, search by intent and a list of changes."],
    ["improved","Диагностика показывает доступные события ввода и источники переопределений.","Diagnostics show observed input events and active overrides."],
    ["fixed","При начале печати Caps Lock и Num Lock сохраняют свои таймеры.","Caps and Num retain their timers when typing starts."]
  ]},
  {version:"3.0.0",date:"2027-01-01",notes:[
    ["added","Виджет раскладки заменяет штатный в той же позиции. ПКМ открывает настройки.","A layout widget replaces the stock one in place. Right-click for Settings."],
    ["added","Память раскладки, профили рабочих пространств и мини-индикатор у курсора включаются по желанию.","Opt into layout memory, workspace profiles and a tiny caret tag."],
    ["added","Конструктор, восемь стилей, галерея, обмен кодами и сравнение вариантов.","A designer, eight styles, gallery, sharing codes and side-by-side previews."],
    ["improved","Избранное, история настроек, диагностика и откат версии доступны из панели.","Favorites, settings history, diagnostics and version rollback are available in the panel."]
  ]},
  {version:"2.1.0", date:"2027-01-01", notes:[
    ["added","История версий и проверка обновлений прямо в настройках.","Release history and GitHub updates are now in Settings."],
    ["improved","Для курсора ввода можно выбрать резервную позицию. В диагностике виден источник координат.","Choose a fallback for the text caret and see the coordinate source in diagnostics."],
    ["fixed","Индикатор появляется сразу у мыши, без скачка от края экрана.","The first frame appears at the pointer instead of jumping from the screen edge."],
    ["fixed","Уточнены координаты AT-SPI. Для foot и других Wayland-приложений доступен дополнительный модуль.","Improved AT-SPI positioning. An optional bridge supports foot and other Wayland clients."]
  ]},
  {version:"2.0.0",date:"2027-01-01",notes:[
    ["added","Свободное размещение, привязка к мыши и курсору ввода, запретные зоны.","Free placement, pointer and caret anchors, and exclusion zones."],
    ["added","Шесть новых стилей, свои цвета, редактор движения и звуки.","Six new styles, custom colors, a motion editor and sound effects."],
    ["improved","Профили мониторов и приложений, пресеты для тем, поиск и отмена изменений.","Monitor and app profiles, theme presets, search and undo."]
  ]},
  {version:"1.5.0",date:"2026-12-31",notes:[
    ["improved","Боковая навигация, закреплённый образец и миниатюры стилей.","Sidebar navigation, a pinned preview and style thumbnails."],
    ["added","Выбор позиции на схеме монитора и точный ввод чисел.","Monitor diagram and exact numeric input."]
  ]},
  {version:"1.4.1",date:"2026-12-31",notes:[
    ["added","Язык настроек RU/EN теперь выбирается отдельно от языка индикатора.","The RU/EN settings language is independent of the indicator language."]
  ]},
  {version:"1.4.0",date:"2026-12-31",notes:[
    ["added","Общая карточка для раскладки и блокировок с отдельными таймерами.","One card for layouts and locks with separate timers."],
    ["fixed","Длинные названия в типографике больше не обрезаются при переключении.","Long names in Typography stay visible during transitions."]
  ]},
  {version:"1.3.1",date:"2026-12-31",notes:[
    ["fixed","Состояния Caps Lock и Num Lock сверяются отдельно для каждой клавиатуры.","Caps Lock and Num Lock changes are checked per keyboard."]
  ]},
  {version:"1.3.0",date:"2026-12-31",notes:[
    ["added","Пять стилей, четыре эффекта, профили приложений и переводы на 50 языков.","Five styles, four effects, application profiles and 50 translations."]
  ]},
  {version:"1.0.0",date:"2026-12-30",notes:[
    ["added","Первый индикатор раскладки с поддержкой тем Omarchy, XKB и Fcitx5.","First layout indicator with Omarchy themes, XKB and Fcitx5 support."]
  ]}
]
const current = releases[0].version
function valid(value) {
  return typeof value === "string" && /^(?:0|[1-9]\d{0,5})(?:\.(?:0|[1-9]\d{0,5})){2}$/.test(value)
}
function newer(value, installed) {
  if (!valid(value) || !valid(installed)) return false
  const a = value.split("."), b = installed.split(".")
  for (let i=0;i<3;i++) if (a[i] !== b[i]) return Number(a[i]) > Number(b[i])
  return false
}
function due(time, now) { return !time || time > now || now - time >= 86400000 }
if (typeof module !== "undefined") module.exports = {valid,newer,due,releases,current}
