// Short, local explanations. The label, range, active source and default are
// supplied separately so the same text works inside a profile and in search.
const hints = {
  settingsLanguage:["Меняет язык панели, не затрагивая уведомления.","Changes the settings language independently of notifications."],
  name:["Имя собственного пресета. Для сохранения выбери уникальное название.","Give your preset a unique name before saving."],
  appId:["Выбери класс открытого приложения или введи его вручную.","Choose the class of an open application or enter it manually."],
  workspaceId:["Имя или номер рабочего пространства Hyprland.","Hyprland workspace name or number."],
  maxVisibleLayouts:["Ограничивает число кодов в строке раскладок.","Limit the number of codes in the layout strip."],
  margin:["Общий отступ от краёв, если нет отдельных значений по осям.","Edge spacing when no per-axis margins are set."],
  hideOnType:["Убирает строку раскладки, чтобы она не закрывала текст. Таймеры Caps и Num продолжают работать.","Clears the layout row so you can see your text. Caps and Num keep their timers."],
  typingEffect:["Мгновенный режим пропускает анимацию выхода. Метка остаётся до конца таймера, если известна позиция курсора.","Instant skips the exit animation. A tag stays until timeout if caret coordinates are available."],
  typingTrigger:["Стрелки тоже двигают курсор. Выбери изменение текста, чтобы реагировать только на вставку или удаление.","Arrow keys also move the caret. Choose edits to respond only to insertion or deletion."],
  placement:["Выбери опору для карточки. По контексту: курсор ввода, мышь, затем сетка. В полном экране — сетка.","Choose an anchor. Context aware tries caret, pointer, then grid. Fullscreen uses the grid."],
  position:["Указывает край или центр экрана либо активного окна.","Choose an edge or the center of the screen or active window."],
  side:["Автовыбор переносит карточку на другую сторону, если она не помещается.","Auto switches sides when the card would not fit."],
  pointerGap:["Расстояние от указателя или строки текста до карточки, до масштабирования.","Distance between the pointer or text line and the card, before scaling."],
  caretFallback:["Позиция для приложений без координат. Последняя точка действует три секунды в том же окне.","Used when coordinates are missing. The last point lasts three seconds in the same window."],
  smartSide:["Учитывает границы окна и направление движения, чтобы оставить строку свободной.","Uses window edges and movement direction to keep the line clear."],
  followPointer:["Карточка двигается вместе с мышью, пока видна.","Move the visible card with the pointer."],
  miniEnabled:["Небольшая метка рядом со строкой текста. Нужны координаты курсора ввода.","Adds a small mark beside the line. Requires caret coordinates."],
  miniReplace:["Вместо большой карточки оставляет только метку. Без координат работает обычный показ.","Use just the tag when the caret is available, otherwise keep the main card."],
  miniTyping:["Показывает метку без смены раскладки по событиям AT-SPI.","Show the tag on AT-SPI input events even without a layout switch."],
  miniHide:["Убирает метку при вводе независимо от таймера основной карточки.","Hide the tag on input independently of the card timer."],
  miniStyle:["Выбери форму метки. Точка и линия не содержат букв.","Choose the tag shape. Dot and line omit the letters."],
  miniGap:["Отступ маленькой метки от строки текста.","Space between the small tag and the text line."],
  settingsMode:["Выбери режим вверху окна. Основной показывает девять частых настроек. Расширенный открывает все разделы. Поиск работает в обоих режимах.","Choose a mode at the top. Simple shows nine essentials. Advanced opens all sections. Search works in both modes."],
  helpLevel:["F1 и кнопка информации работают при любом уровне подсказок.","F1 and the info button work at every hint level."],
  density:["Меняет высоту строк в настройках, не размер уведомления.","Changes the height of settings rows without resizing the notification."],
  rightClick:["Выбери быстрый сброс или меню с избранным, сбросом и копированием ключа JSON.","Choose quick reset or a menu with favorites, reset and the JSON key."],
  rememberPage:["Возвращает к последнему разделу без восстановления черновиков и тестового текста.","Reopen the last page without restoring drafts or sample text."],
  hideAdvice:["Убирает советы из настроек. Системные уведомления не затрагиваются.","Hide suggestions in settings. System notifications are unaffected."],
  style:["Определяет форму и состав карточки. Выбор стиля отключает конструктор.","Sets the card layout. Choosing a style turns off the designer."],
  preset:["Применяет сразу несколько параметров. Изменение можно отменить через Ctrl+Z.","Sets several options together. Undo with Ctrl+Z."],
  material:["Меняет фон и обводку. Системный вариант следует теме Omarchy.","Controls the fill and outline. System follows the Omarchy theme."],
  size:["Масштаб всей карточки вместе с текстом и отступами.","Scale the whole card, including text and spacing."],
  uiLanguage:["Язык подписей индикатора. Язык настроек выбирается отдельно вверху.","Language of the indicator labels. Choose the settings language separately above."],
  showIcon:["Добавляет значок к стилям с рядом раскладок.","Adds an icon to styles with a layout strip."],
  showLabel:["Выводит подпись над кодами в классическом стиле.","Show a caption above the codes in Classic."],
  showAllLayouts:["Оставь выключенным, чтобы видеть только активный язык.","Turn off to show only the active language."],
  displayDuration:["Сколько видна раскладка после переключения. 1000 мс — одна секунда.","How long the layout stays visible. 1000 ms is one second."],
  lockDuration:["Отдельный таймер Caps Lock и Num Lock. Повторное нажатие запускает его заново.","Independent Caps and Num timers. Press again to restart the timer."],
  adaptiveTimer:["Меняет время показа при нескольких переключениях подряд.","Adjusts dwell time for consecutive switches."],
  adaptiveSpeed:["Ускоряет переходы, когда язык меняется несколько раз подряд.","Speeds up transitions during rapid switching."],
  animationsEnabled:["Управляет движением карточки. Отключение анимации в системе имеет приоритет.","Controls card motion. System reduced motion takes precedence."],
  motion:["Меняет переход между раскладками внутри уже открытой карточки.","Changes the transition between layouts in a visible card."],
  animationOut:["Длительность обычного исчезновения. При вводе используется отдельный эффект.","Normal exit duration. Typing uses its own effect."],
  animationIn:["Сколько длится появление карточки на экране.","Duration of the card entrance."],
  animationSwitch:["Время перехода от предыдущего языка к новому.","Time to transition from the previous language to the new one."],
  enterEffect:["Как карточка появляется после переключения.","How the card appears after switching."],
  exitEffect:["Как карточка исчезает по таймеру.","How the card disappears on timeout."],
  progress:["Показывает, сколько времени осталось до закрытия.","Shows the time left before dismissal."],
  progressStyle:["Выбери линию, контур, круг, сжатие или затухание для отсчёта времени.","Choose a line, perimeter, circle, shrinking or dimming countdown."],
  direction:["Направление движения карточки при входе и выходе.","Direction of travel during entry and exit."],
  easing:["Определяет, как меняется скорость внутри перехода.","Controls changes in speed during a transition."],
  letters:["Эффект смены букв кода, независимо от движения всей карточки.","Transition for the code letters independent of card motion."],
  zoom:["Насколько уменьшается карточка в начале и конце анимации.","How much the card shrinks during entry and exit."],
  travel:["Длина пути при появлении и исчезновении со сдвигом.","Distance traveled in sliding entrances and exits."],
  combineLayout:["Размещает раскладку и блокировки в одной карточке с раздельными таймерами.","Share a card between layout and locks with separate timers."],
  combineLocks:["Показывает Caps и Num вместе, если оба таймера активны.","Combine Caps and Num when both timers are active."],
  layoutLocks:["Добавляет состояние блокировок при смене языка.","Include lock status when switching layout."],
  rowMotion:["Анимирует добавление и удаление строк объединённой карточки.","Animate rows entering and leaving a combined card."],
  smoothResize:["Плавно меняет размер при изменении содержимого.","Ease size changes when the content changes."],
  fadeNames:["Смешивает старое и новое название языка при смене.","Crossfade the old and new language names."],
  persistentCaps:["Оставляет предупреждение после исчезновения карточки, пока Caps включён.","Keep a warning after the card closes while Caps is on."],
  lockColors:["Различает включение и выключение цветом.","Use distinct colors for on and off states."],
  soundEnabled:["Воспроизводит короткий сигнал при смене языка или блокировки.","Play a short sound for layout and lock changes."],
  volume:["Громкость только звуков плагина. Системный уровень не меняется.","Volume of plugin sounds only. System volume stays unchanged."],
  differentOff:["Использует отдельный сигнал при выключении блокировки.","Use a separate sound when a lock turns off."],
  customSound:["Укажи имя файла WAV без пути из папки звуков плагина.","Enter the WAV filename without a path from the plugin sounds folder."],
  barStock:["Возвращает стандартный виджет в то же место, оставляя уведомления активными.","Display the original widget in place while keeping notifications active."],
  barStyle:["Определяет, как активная раскладка выглядит в панели.","Appearance of the active layout on the bar."],
  barSingle:["Оставляет индикатор на панели даже при единственной раскладке.","Keep the widget visible even with a single layout."],
  barColors:["Использует отдельные цвета кодов на панели.","Use per-layout colors on the bar."],
  barAnimate:["Плавно меняет подпись виджета при переключении.","Animate the widget label when switching."],
  barWheel:["Меняет направление прокрутки между раскладками или отключает её.","Reverse or disable switching layouts by scrolling."],
  memory:["Запоминает XKB по классу приложения или до закрытия отдельного окна.","Remember XKB by application class or until each window closes."],
  preference:["При фокусе можно выбрать язык, предупредить о несовпадении или исключить приложение из памяти.","Set a layout on focus, warn on a mismatch or exclude the app from memory."],
  preferred:["Код XKB, с которым сравнивается текущая раскладка при фокусе.","XKB code to compare with the current layout on focus."],
  smart:["Адаптирует показ к контексту активного окна.","Adapt display to the active window context."],
  fullscreen:["Правило для развёрнутых на весь экран окон.","Rule for windows occupying the whole screen."],
  games:["Особый режим уведомлений для распознанных игр.","Notification policy for recognized games."],
  dndMode:["Как вести себя при системном режиме «Не беспокоить».","Behavior while system Do Not Disturb is on."],
  streaming:["Вручную включает профиль презентации, например для OBS.","Activate presentation mode manually, for example with OBS."],
  autoRecord:["Реагирует на штатную запись экрана Omarchy.","React to Omarchy’s built-in screen recorder."],
  streamMode:["Определяет, что увидят зрители. Для другого монитора нужен второй экран.","Choose what viewers see. Other monitor requires a second display."],
  streamMute:["Убирает звуки плагина во время презентации.","Mute plugin sounds during presentations."],
  recordingStyle:["Временно заменяет обычное оформление на время записи.","Temporarily replace the normal style during recording."],
  historyEnabled:["Хранит локально до 20 предыдущих настроек для восстановления.","Keep up to 20 previous configurations locally for recovery."],
  statistics:["Считает переключения и время раскладок локально за 31 день.","Count switches and layout time locally for 31 days."],
  convertEnabled:["По команде convert читает выделение через AT-SPI для предпросмотра и копирования. Не изменяет документ.","The convert command reads the selection via AT-SPI for preview and copying. It never edits the document."],
  autoCheck:["При открытии настроек проверяет GitHub не чаще раза в сутки.","Check GitHub at most once a day when settings open."],
  designer:["Заменяет готовый стиль собственным набором элементов.","Replace the built-in style with your own set of elements."],
  parts:["Перетаскивай элементы или меняй порядок стрелками.","Drag elements or reorder them with arrow keys."],
  shape:["Форма подложки в конструкторе.","Shape of the designer background."],
  alignment:["Выравнивание элементов внутри карточки.","Align elements inside the card."],
  elementGap:["Расстояние между соседними элементами конструктора.","Space between neighboring designer elements."],
  customLook:["Заменяет цвета текущей темы выбранными вручную.","Replace theme colors with your own."],
  followSystemCorners:["Использует радиус углов текущей темы Omarchy.","Use the current Omarchy corner radius."],
  cornerSize:["Радиус скругления в пикселях. Ноль оставляет прямые углы.","Corner radius in pixels. Zero gives square corners."],
  outlineWidth:["Толщина рамки. Ноль убирает обводку.","Border thickness. Zero removes the outline."],
  opacity:["Меньше значение — прозрачнее подложка.","Lower values make the background more transparent."],
  activeMonitorOnly:["Оставляет уведомление на одном экране вместо всех.","Show notifications on one display rather than all of them."],
  monitor:["Автоматический выбор следует за активным экраном.","Automatic follows the active display."],
  showOnStartup:["Показывает текущую раскладку при запуске оболочки.","Show the current layout at shell startup."],
  snap:["Притягивает свободную позицию к середине или краям при перетаскивании.","Snap the free position to the center or edges while dragging."],
  respectBar:["Исключает место, зарезервированное панелью.","Exclude space reserved for the bar."],
  avoidOverlaps:["Отодвигает карточку от системных панелей и перекрытий.","Move the card away from system overlays."],
  avoidPointer:["Оставляет свободное место вокруг мыши.","Keep space around the pointer."],
  avoidNotices:["Учитывает примерную область уведомлений Omarchy.","Allow for the approximate area of Omarchy notifications."],
  avoidDock:["Учитывает размер дока на выбранном краю.","Allow for the dock along the selected edge."],
  avoidOsd:["Старается не закрывать системные индикаторы громкости и яркости.","Try to avoid system volume and brightness overlays."],
  hidden:["Не показывает уведомления в этом профиле.","Suppress notifications in this profile."],
  insertMode:["Показывает замену текста, если приложение сообщает режим через AT-SPI.","Show overwrite mode when reported through AT-SPI."],
  scrollLock:["Требует привязку клавиши и доступный индикатор устройства.","Requires a key binding and a readable device LED."],
  batteryThreshold:["Предупреждает, когда заряд опускается до выбранного процента.","Warn when the charge drops to this percentage."]
}
const grouped = [
    [/^(capsLock|numLock)$/,["Показывает переключение блокировки. Требуются привязки клавиш.","Show lock changes. Requires key bindings."]],
    [/^bar(Left|Right)$/,["Действие кнопки мыши на виджете панели.","Mouse button action on the bar widget."]],
    [/^bar(Caps|Num)$/,["Отображает включённую блокировку рядом с кодом языка.","Show the active lock beside the layout code."]],
    [/Sound$/,["Выбери сигнал для этого события. Для прослушивания нажми ▶.","Choose a sound for this event. Press ▶ to listen."]],
    [/^(keyboard|mouse)/,["Сообщает о событии устройства, если система передаёт его состояние.","Notify about the device event if reported by the system."]],
    [/^(free|margin)[XY]$/,["Задаёт положение по этой оси относительно рабочей области.","Position along this axis in the usable area."]],
    [/^[xy][12]$/,["Координата контрольной точки кривой скорости в процентах.","Speed curve control point coordinate in percent."]],
    [/Color$|^(colors|barTints)$/,["Выбери образец или введи цвет в формате #RRGGBB.","Pick a swatch or type a #RRGGBB color."]],
    [/Scale$|Size$|miniOpacity/,["Процент от базового значения. Изменение видно на образце.","Percentage of the base value. Check the sample as you adjust it."]],
    [/^(aliases|titles|glyphs)$/,["Переопределяет оформление только выбранной раскладки.","Override the appearance of only the selected layout."]]
]
function hint(key,lang) {
  const pair = hints[key] || grouped.find(entry => entry[0].test(key))?.[1]
  return pair?.[lang === "ru" ? 0 : 1] || ""
}

const terms = {
  settingsMode:"основной простой минимальный расширенный advanced simple basic minimal",
  motion:"эффекты анимации effects animations",behavior:"автоматизация automation",
  interfacePage:"система system",
  hideOnType:"мешает печатать мешает писать убрать при вводе скрыть при печати hide when typing",
  placement:"возле текста у курсора свободный мышь pointer caret grid сетка",
  displayDuration:"слишком долго длительность таймер время timeout too long",
  soundEnabled:"убрать звук выключить звук mute disable sound",barStock:"вернуть стандартный original stock",
  followSystemCorners:"скругление углов rounded corners",games:"не показывать в играх hide in games",
  typingTrigger:"стрелки клавиши изменение текста arrows edits",cursor:"каретка курсор ввода caret cursor",
  news:"история изменений changelog",updates:"обновить github update"
}
function swap(text) {
  const a = "qwertyuiop[]asdfghjkl;'zxcvbnm,.", b = "йцукенгшщзхъфывапролджэячсмитьбю"
  return [...text].map(c => a.includes(c) ? b[a.indexOf(c)] : b.includes(c) ? a[b.indexOf(c)] : c).join("")
}
function rank(query,key,words) {
  if (!query) return 1
  const title = words.join(" ").toLowerCase()
  const alternate = terms[key] || ""
  function score(q) {
    if (words.some(w => w && w.toLowerCase() === q)) return 8
    if (alternate.includes(q)) return 6
    if (title.includes(q)) return 5
    return q.split(/\s+/).every(t => (title+" "+alternate).includes(t)) ? 3 : 0
  }
  return Math.max(score(query),query.length > 1 ? score(swap(query))-1 : 0)
}
function differences(current,before,limit) {
  const list = []
  function visit(a,b,path) {
    if (list.length >= limit || JSON.stringify(a) === JSON.stringify(b)) return
    const obj = v => v && typeof v === "object" && !Array.isArray(v)
    if ((obj(a) || a === undefined) && (obj(b) || b === undefined) && (obj(a) || obj(b))) {
      for (const k of new Set(Object.keys(a || {}).concat(Object.keys(b || {})))) visit(a?.[k],b?.[k],path.concat(k))
    } else list.push({path,from:b,to:a})
  }
  visit(current,before,[])
  return list
}
if (typeof module !== "undefined") module.exports = {hint,rank,swap,differences}
