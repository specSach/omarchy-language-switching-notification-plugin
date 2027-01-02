# Language OSD_nt

[Русский](README.md) · **English** · [Install](#install) · [Settings](#settings) · [Configuration](#config) · [IPC](#ipc) · [Changelog](CHANGELOG.md)

I switch between English and Russian throughout the day. I wanted to see the result as I typed, without looking up at the bar. This Omarchy Shell plugin shows a small, click-through keyboard indicator at the bottom right of the focused monitor.

![Switching keyboard layouts, changing styles and hiding on typing](preview.gif)

[Compare all 19 styles](docs/styles-en.gif). Switching again updates the card in place, without stealing focus or adding entries to notification history.

**New in 3.2:** [Simple and Advanced settings](#v32). [Cursor and typing](#v31) · [Bar widget, layout memory, designer and gallery](#v3).

<a id="install"></a>
## Install

Tested with Omarchy 4.6.3, Hyprland 0.57.2 and Quickshell 0.3.2. If needed, configure your layouts under **Setup → Keyboard → Keyboard Inputs**. Keep using your existing shortcut or click the layout widget in the bar.

With `--enable`, Omarchy replaces the stock layout widget and restores it when you disable this plugin. Omit the flag to install without enabling. Plugins run inside the shell process with your user permissions.

```sh
omarchy plugin add https://github.com/specSach/omarchy-language-switching-notification-plugin.git --enable
```

Run `omarchy-shell osd.language_nt preview` to check the current layout. A single XKB layout stays quiet unless you switch input methods or use the optional lock-key integration.

**Already installed?** Use Omarchy to update. For Git installations, this command follows the upstream branch, which may differ from a release or a [Marketplace](https://plugins.omarchy.org/) snapshot. If you require a reviewed build, compare the listing’s commit SHA with the branch head before updating.

```sh
omarchy plugin update osd.language_nt
omarchy restart shell
```

Quickshell can keep the previous service in memory across updates. Restarting the shell once loads the new code. Existing configuration keys remain supported. Select **Original** to restore the previous appearance and timing.

**Upgrading from 1.3.0:** if you use Caps Lock and Num Lock notifications, add the two [release bindings](#integration) with `release = true`. Updates do not overwrite your `bindings.lua`.

| Action | Command |
|---|---|
| Disable | `omarchy plugin disable osd.language_nt` |
| Enable | `omarchy plugin enable osd.language_nt` |
| Check installation | `omarchy plugin list` |
| Remove | `omarchy plugin remove osd.language_nt` |

**After removal**, `~/.config/omarchy/osd.language_nt.json` and local history in `~/.local/state/omarchy/osd.language_nt.*.json` remain available for reinstallation. Remove any bindings you added for this plugin from `bindings.lua`. If you built the caret bridge, log out of Hyprland and back in to unload it. You can then remove `caret-*.so` from `~/.local/share/omarchy/osd.language_nt/`.

<a id="v32"></a>
## Two settings modes · 3.2

Right-click the layout widget and choose **Simple** or **Advanced** in the header. You can also focus the switch with `Tab` and use `←` / `→`. Your choice is remembered independently of profiles. Switching modes does not change the indicator or consume an undo step.

**Simple** opens by default. Below the preview are nine controls: style, size, placement, display duration, hide on typing, animations, sound, Caps Lock and Num Lock. **Reset essentials** affects only those settings. Press `Ctrl+Z` to undo it.

<img src="docs/simple-en.png" width="632" alt="Simple mode with nine settings and a live preview">

**Advanced** has eight tabbed categories: Design, Position, Cursor & typing, Effects, Indicators, Automation, Profiles and System. Switching back from Simple restores the last advanced tab. Enable **System → Interface → Remember last page** to restore it after closing the panel too.

`Ctrl+F` searches both modes. A result outside Simple opens the relevant advanced tab without changing your preference for the next launch. The JSON key is `settingsMode`: `basicMode` or `advancedMode`. Explicit preferences from 3.1 are respected.

<a id="v31"></a>
## Cursor and typing · 3.1

Enable **Hide when typing starts** in Simple mode. Open **Advanced → Cursor & typing** for more options. Hiding is off by default. If you enabled it in 3.0, the layout now disappears immediately on the first detected caret movement. Caps and Num keep their own timers.

<img src="docs/cursor-en.png" width="740" alt="Typing preview with caret movement and text edit options">

- **Hide instantly** skips the exit animation. You can also fade over 60 ms or shrink to a tag until timeout. Shrinking requires caret coordinates but does not require the separate mini indicator to be enabled.
- **Caret movement** uses Wayland geometry or AT-SPI events. Arrows and clicks may trigger it. **Text edits only** uses AT-SPI insertion and deletion events, including paste. If the application does not send them, the regular timer applies. Detection does not inspect editor contents or intercept key presses.
- Select a layout in the sample field and type. Drag the card to set its side and gap. Scenarios simulate input inside Settings. Sample text is not saved. Override behavior under **Applications**.
- **Diagnostics** shows the last geometry check and observed app events. Missing events do not prove lack of support. Close Settings, switch layouts in the target field, type and return to Diagnostics.

```json
{
  "placement": "caret",
  "hideOnType": true,
  "typingEffect": "instant",
  "typingTrigger": "movement",
  "profiles": {
    "code": {"typingTrigger": "edits", "typingEffect": "quickFade"},
    "foot": {"hideOnType": false}
  }
}
```

Use `typingEffect: "collapseTag"` to shrink. Individual options can be set without replacing your JSON.

### Getting around Settings

Use **System → Interface** for row density, right-click actions, page memory and hints.

<img src="docs/help-en.png" width="740" alt="Contextual help with current and default values, trial mode and favorites">

- Hover over a setting, click **ⓘ** or press **F1**. **Try it** previews supported changes without writing them until **Apply**. Normal editing still uses autosave.
- **Ctrl+F** accepts queries like “hide when typing”, “too long” and words typed with the wrong English/Russian layout. **Alt+← / →** navigates the page history inside Settings.
- Dots mark changes and overrides. **Profiles** shows active overrides. **Changed settings** compares your preferences with defaults. **Recent edits** compares saved snapshots.
- Reset a modified section at the bottom of its page. **Ctrl+Z** undoes a reset. Right-click resets individual controls or opens the setting menu if configured.

<a id="v3"></a>
## Using 3.0

**Bar.** Enabling the plugin replaces `omarchy.keyboard-layout` in place. Disabling or removing it through Omarchy restores the built-in widget. The default section is `centerEnd` if no widget was present. After upgrading from 2.x, restart the shell and run `omarchy plugin enable osd.language_nt` if the stock widget is still present.

Left-click for the next layout, right-click for Settings, scroll either way. Configure actions, text size, icons, locks, single-layout visibility and colors in **Bar**. The stock option loads Omarchy’s original component in the same slot while the OSD stays active.

<img src="docs/bar-en.png" width="740" alt="Bar widget settings">

**Behavior.** XKB memory is off by default. Per-app mode stores up to 200 app class and layout code pairs locally. Window memory lasts until a window closes. Under **Applications**, set a layout on focus, warn on mismatch or exclude an app from memory. You can still switch manually. External Fcitx engines are not forced to change groups. Override order: global → theme → screen → workspace → application → layout.

```json
{
  "memory": "application",
  "profiles": {
    "foot": {"preference": "force", "preferred": "EN"},
    "firefox": {"preference": "warn", "preferred": "RU"},
    "gamescope": {"preference": "exclude"}
  },
  "workspaces": {"2": {"placement": "window", "position": "top"}},
  "languages": {"RU": {"style": "island", "displayDuration": 1200, "languageSound": "pop"}}
}
```

Enable **Sounds** for per-layout effects. Persistent Caps Lock requires [lock events](#integration). Use **Streaming and presentation** manually for OBS or automatically for Omarchy recordings. Other monitor hides the OSD on a single screen. System DND can mute, hide, use Micro, keep only layout notifications or leave behavior unchanged.

**Position.** Window uses the active window bounds. Context aware tries the text caret, pointer and grid in order, preferring the grid in fullscreen. Automatic side selection considers available space. **Cursor & typing → Tag** adds a tag, dot, line or capsule only when [caret geometry](#caret) is available. If absent, the main OSD follows its fallback. To trigger the tag while typing, turn off hiding and enable AT-SPI movement events.

**Appearance.** Reorder designer elements by dragging or using the arrow keys. Compare shows two variants and saves only on Apply. The motion editor offers six character effects and five countdown styles. Star a setting in `Ctrl+F` to pin it. Find the setup wizard under **System → Tools**.

**Gallery.** Six designs ship offline. Fetch from GitHub requests [gallery.json](gallery.json) from `raw.githubusercontent.com` on demand. Preview a preset, save it or confirm replacing an existing entry. Copy code shares the current design as an `NT3.` code. Paste code previews it locally. Only validated JSON designs are accepted. Profiles, statistics and global preferences are excluded.

<img src="docs/gallery-en.png" width="740" alt="Gallery with preset preview and installation">

**Correct text.** Enable correction in **Advanced → System → Tools**. Select up to 8192 characters and invoke `omarchy-shell osd.language_nt convert` with the field focused, e.g. through a custom binding. The plugin reads the selection once via AT-SPI and skips password fields. If the selection is unavailable, paste text into the panel manually.

Choose the source and destination layouts and preview the result. For example, US → RU converts `Ghbdtn` to `Привет`. Click **Copy result**, return to your app and paste it yourself. Since 3.2.2, conversion is copy-only: the plugin never edits your document, simulates keystrokes or writes the text to disk. Preview maps physical key positions via `libxkbcommon` without changing the clipboard.

**Tools.** Under `~/.local/state/omarchy/osd.language_nt.*.json`, `history` keeps up to 20 saves, `memory` stores app preferences and optional `statistics` tracks switches and unlocked layout time, including idle time, for the last 31 days. History and statistics can be disabled or cleared. Click a history entry to restore it, `Ctrl+Z` to undo.

Use **Diagnostics** to check dependencies or explicitly build and load the optional [Wayland module](#caret) from local source. Plugin versions are managed outside the settings panel.

<a id="settings"></a>
## Settings

```sh
omarchy-shell osd.language_nt settings
```

With the optional [menu entry](#integration), use **Setup → Keyboard → Language OSD Settings**. For an existing entry, change just its `label`.

<img src="docs/settings-en.png" width="810" alt="Settings with sidebar navigation, a pinned preview and appearance controls">

Choose **⋯ → English** to switch from the default Russian. Wide windows also show **RU / EN** next to **Preview**. The choice is saved automatically. The OSD and its preview keep their own language.

Choose **Layout**, **Caps** or **Num** below the sample. Click again to cycle through layouts or toggle a simulated lock. Click Layout followed by Caps to see a combined notification. **Preview** also displays a demo on the selected screen. These actions never change your actual input or lock keys.

The preview stays in view as you scroll. Changes save automatically. Click the status at the bottom of the sidebar for details. On narrow screens the sidebar collapses to icons with tooltips.

| Inside the panel | Action |
|---|---|
| `Ctrl+1` … `Ctrl+5` | Appearance, Position, Motion, Indicators, Behavior |
| `Ctrl+P` | Preview on the desktop |
| `Ctrl+F` | Search by English or Russian label or JSON key |
| `Ctrl+Z` / `Ctrl+Shift+Z` | Undo / redo. Up to 30 actions per session; a slider drag counts as one action |
| Right-click | Reset a toggle, selector or slider. In a profile this restores the inherited value |
| `Tab` / `Shift+Tab` | Next / previous control |
| `↑` / `↓`, `Enter` or `Space` | Navigate sections and lists, select an option |
| `←` / `→` | Adjust a slider or change the panel language |
| `Esc` | Cancel editing, dismiss a list or dialog, or close the panel |

<a id="updates"></a>
### What's new and updates

Select **⋯ → What's new**. Click a version to expand its notes. The history works offline.

<img src="docs/news-en.png" width="810" alt="Light theme release history with new features, improvements and fixes">

In **System → About**, check GitHub manually or opt into checks when opening settings, at most once every 24 hours. Starting with 3.2.1, automatic checks are off by default. Explicit `autoCheck` preferences are respected. This requires Python and access to `api.github.com`. The version, check time and read marker are stored separately in `~/.local/state/omarchy/osd.language_nt.updates.json`.

Choose **Release notes** to view the changes or **How to update** for instructions. The check reads release metadata only. In-plugin installation and rollback have been removed. [Omarchy handles updates](#install).

### Appearance

Open **Style** and hover over the thumbnails or use the arrow keys to preview a style before applying it. Press `Enter` to commit or `Esc` to cancel. The preset reads **Custom** if your settings no longer match any preset.

![Previewing a style before saving it](docs/picker-en.gif)

The panel hides irrelevant controls without clearing their values. For example, the caption toggle is only visible in Classic.

Use **Colors and sizing** to adjust text, icons, padding and corner radius. Enable custom colors to use the swatches or enter `#RRGGBB`. Text contrast is checked automatically. In **Per-layout appearance**, choose an original code to customize its short label, name, accent and icon. Names and icons appear in styles that include those elements.

| Style | Behavior |
|---|---|
| Dynamic | Icon and active code. Switch again within 520 ms to unfold the other layouts. The card folds back before fading. |
| Classic | Icon, localized caption and sliding selection. |
| Minimal | Icon and layout codes without the caption. |
| Typography | Larger code and the language name translated into the display language. |
| Micro | Only the active code. |
| Keycap | A raised key with a press animation. |
| Underline | A line below the selected code. |
| Status | Colored dot and language name. |
| Dot | Color alone. Use per-layout colors if your theme has similar accents. |
| Terminal | A prompt such as `> layout: EN_`. |
| Split | Rectangular code badge next to the language name. |
| Island / Floating Text | Expanding capsule or unframed text. |
| Edge / Ring | Vertical accent or circular frame. |
| Stack / HUD | Vertical list or bracketed code. |
| Cursor Tag / Keyboard Mini | Code with a caret or a single outlined key. |

Presets change a set of appearance and timing options. **Balanced** pairs Dynamic with Liquid, **Subtle** pairs Minimal with Slide, **Focus** pairs Micro with Roll and **Original** pairs Classic with Slide. They preserve your placement, profiles and custom codes.

**Materials:** System uses Omarchy's popup surface, Solid makes it opaque, Glass adds translucency, Soft tints the background and Accent uses the highlight color as the background. Glass blur depends on your Hyprland rules. Theme colors, fonts, scale, borders and corner radius follow Omarchy.

**Indicator language:** the OSD and its preview follow **Setup → Region → Language** by default (50 locales). Choose **Русский** or **English** to override the system language. Existing `uiLanguage` preferences from 1.4.0 still apply to the indicator. Keyboard layouts are unaffected.

![Classic in Catppuccin and Catppuccin Latte](docs/preview.gif)

### Position

Use the mouse or arrow keys to pick one of nine positions on the [monitor diagram](docs/position-en.png). Corners use both margins, side centers use the margin for their edge, and the center stays centered. Margins are measured before shell scaling.

**Free placement:** drag on the diagram to apply on release, or choose **Move on desktop** for full-screen editing. Drag the card or click where it should go. Hold `Shift` while dragging to bypass snapping to edges and center. Arrow keys move one logical pixel, or ten with `Shift`. Press `Enter` to save or `Esc` to cancel. Coordinates are percentages of available travel after subtracting the card dimensions: `0, 0` is top left, `100, 100` bottom right.

<img src="docs/free-en.png" width="810" alt="Free placement on the monitor diagram and Move on desktop button">

**Mouse pointer** samples the position before the first visible frame. Enable **Follow pointer** to keep tracking until the card disappears. Set the preferred side and distance; near an edge the card can flip sides.

<a id="caret"></a>
**Text caret** uses Wayland or AT-SPI geometry for the focused window without requesting editor contents. Under **If caret is unavailable**, select the pointer (default), the last point in the same window (up to 3 seconds, then grid), grid, free position or hide. After switching layouts, **About → Diagnostics** shows the last source and any fallback reason.

**foot and Telegram Desktop.** An optional native Hyprland plugin exposes the Wayland rectangle for clients without AT-SPI geometry. Tested on Hyprland 0.57.2 with Fcitx5 running. Building requires `gcc`, `pkgconf`, `jq` and headers matching the running Hyprland:

```sh
cd ~/.config/omarchy/plugins/osd.language_nt
bash helpers/caret.sh build
bash helpers/caret.sh load
```

The bridge is stored under `~/.local/share/omarchy/osd.language_nt/` and loads when caret placement is enabled. After a Hyprland upgrade, start a new session and rebuild. Without a compatible bridge, AT-SPI and the selected fallback still work.

Keep IME enabled in `foot`. Fully quit Telegram Desktop, including the tray icon, and launch `env QT_IM_MODULE=wayland telegram-desktop`. The tested input field in Telegram 7.5.4 did not report Wayland coordinates with `QT_IM_MODULE=fcitx`. Support depends on the active field and client protocol implementation.

**Position → Avoidance → Exclusion zones** lets you draw up to eight rectangles. Click a list entry to remove it. The card moves to the nearest free position, or stays at the requested on-screen location if nothing fits. Notification stacks and the system OSD use estimated bounds.

With **Only one monitor** enabled, Auto follows the focused screen at the time of the event. Choose a specific connector to pin the card. Disconnecting it falls back to the focused output. Disable the toggle to show on every monitor.

The bar's reserved space is respected. Overlap avoidance adds room for the dock using Omarchy's sizing rules, recognized edge keyboards and the stock bottom-center OSD. Unrecognized third-party overlays may need manual margins.

### Motion

Click the number next to a slider, type an exact value and press `Enter`. **Advanced** contains timing, row motion, name crossfades and the countdown line. In **Motion editor**, pick separate enter and exit effects, direction, zoom, travel and Bézier easing. Slow playback only affects the sample.

![Transitions between Caps Lock, layout and Num Lock](docs/motion-en.gif)

Switch layouts while a lock notification is visible or press a lock key right after a layout change. The same card grows in place, always ordered layout, Caps Lock, Num Lock. The latest change is emphasized. Each row expires independently. Typography reserves space for the widest language name before switching, so the complete name fits even mid-transition.

The **Motion** tab has separate controls for combining layouts with locks, animating rows, resizing the card and fading language names. **Indicators → Combine notifications** controls whether the two lock keys share a card. To try it without changing keyboard state, run `omarchy-shell osd.language_nt previewLock caps`, `omarchy-shell osd.language_nt demo` and `omarchy-shell osd.language_nt previewLock num` in quick succession.

- **Liquid** stretches the leading edge before the trailing edge catches up. **Slide** moves the selection as one piece.
- **Roll** displays a single code with a vertical transition. **Fade** uses opacity instead of an entrance slide.
- With **adaptive display time** and the default 900 ms base, Micro lasts about 650 ms, other single changes 900 ms, the second quick change 1100 ms, and further changes 1400 ms. Turn the option off for fixed timing.
- **Adaptive speed** shortens travel on repeated switches and skips the transition from the fifth quick change. Omarchy's animation toggle takes precedence. The countdown line is optional and off by default.

### Behavior

In **Automation → Applications**, pick a running app or type its ID. For a display, use **Position → Monitors**. Override individual settings such as style, placement, timing or visibility. Later values win: global settings → current theme → monitor → workspace → application → layout. Each monitor has its own row timers.

**My presets** captures appearance, motion, placement and core indicator settings. Enter a name, choose an icon and save. Apply, rename, duplicate, export or delete from the list. Single-preset export replaces `~/.config/omarchy/osd.language_nt.preset.json`; import adds one uniquely named preset. **Theme presets** links a copy to the current theme. Appearance edits then stay with that theme. Remove the link to restore global values.

Smart profiles select Minimal for supported terminals and editors, Dynamic for Telegram and common browsers, and Micro for games and fullscreen windows. Fullscreen Impress presentations hide the card. Detection is based on window IDs and cannot identify every application.

Choose Auto, Micro or Hide independently for games and fullscreen apps. Priority: exact `profiles` entry → game rule → fullscreen rule → smart profile → global style. To check a window's ID, use `hyprctl -j activewindow | jq -r '.class'`.

### Indicators

<img src="docs/locks-en.png" width="400" alt="Caps Lock arrow, Num Lock digits and a combined notification">

Caps Lock uses ⇪ and the theme's warning color, Num Lock uses `123` and the accent color. Inactive states are muted. Both the key name and ON/OFF label remain readable in monochrome themes.

- In [Indicators](docs/indicators-en.png), enable either notification independently, choose separate colors and adjust display time from 250 ms to 10 seconds. The default is 1.2 seconds.
- Press both keys in quick succession on the same keyboard to see two rows. The last changed key appears in bold. Turn off **Combine notifications** to show only the latest change.
- Optionally show active lock icons on layout changes. This is off by default.
- The **▷** buttons next to Caps Lock and Num Lock work even with notifications disabled. Click again before the card disappears to preview the opposite state. Previews never change keyboard state.

**Extra indicators** are off by default. Scroll Lock requires the binding below and a readable LED in `/sys/class/leds`. Insert/Overwrite needs an app that exposes `overwrite-mode` or `overwrite` via AT-SPI, or sends the state via IPC. Keyboard connections use Hyprland's device list. Mouse and keyboard battery warnings require UPower percentage readings.

**Sounds** are off by default. Select from four short effects for layouts, Caps Lock and Num Lock, adjust volume or set a separate off sound. For a local sample, put a WAV file in `~/.config/omarchy/osd.language_nt.sounds/`, enter its filename without the path and choose **Local file**. Click ▷ to listen. Keep it short: playback is limited to 48,000 samples and 1.8 seconds.

<a id="integration"></a>
## Optional integration

**Menu.** Merge this entry into `~/.config/omarchy/extensions/omarchy-menu.jsonc`, keeping any existing entries:

```json
{
  "setup.keyboard.language_nt": {
    "icon": "󰌌",
    "label": "Language OSD Settings",
    "action": "omarchy-shell osd.language_nt settings"
  }
}
```

**Caps Lock and Num Lock.** On Lua-based Omarchy, add the following lines to `~/.config/hypr/bindings.lua`. If the first two are already there, only add the last two:

```lua
hl.bind("Caps_Lock", hl.dsp.event("osd.language_nt:caps"), { non_consuming = true, ignore_mods = true })
hl.bind("Num_Lock", hl.dsp.event("osd.language_nt:num"), { non_consuming = true, ignore_mods = true })
hl.bind("Caps_Lock", hl.dsp.event("osd.language_nt:caps:up"), { release = true, non_consuming = true, ignore_mods = true })
hl.bind("Num_Lock", hl.dsp.event("osd.language_nt:num:up"), { release = true, non_consuming = true, ignore_mods = true })
```

Optional Scroll Lock binding:

```lua
hl.bind("Scroll_Lock", hl.dsp.event("osd.language_nt:scroll"), { release = true, non_consuming = true, ignore_mods = true })
```

Run `hyprctl reload` followed by `hyprctl configerrors`. The latter should be empty. The bindings pass input through. XKB may clear the lock only on release. The plugin compares each physical keyboard with its own previous state and skips unconfirmed or conflicting transitions. Without release bindings a long hold can result in a missed unlock. Remove the snippets if you uninstall the plugin.

<a id="config"></a>
## Configuration

The settings panel creates `~/.config/omarchy/osd.language_nt.json` on first edit. To edit it manually, use **⋯ → Open JSON**. Only include the keys you want to change. Use JSON without comments or trailing commas.

Example: custom labels and colors, Minimal for VS Code, no card in OBS, and a larger top-right card on the external monitor:

```json
{
  "style": "dynamic",
  "motion": "liquid",
  "smart": true,
  "aliases": { "EN": "ENG", "RU": "РУС" },
  "colors": { "EN": "#89b4fa", "RU": "#a6e3a1" },
  "profiles": { "code": "minimal", "com.obsproject.studio": "hide" },
  "screens": { "DP-1": { "position": "top-right", "marginY": 32, "size": 115 } }
}
```

For a single code with a fixed 700 ms timeout:

```json
{ "style": "micro", "displayDuration": 700, "adaptiveTimer": false }
```

Free placement with a top-right exclusion zone and a terminal override:

```json
{
  "placement": "free", "freeX": 72.5, "freeY": 85,
  "zones": [{ "x": 75, "y": 0, "w": 25, "h": 30 }],
  "profiles": { "foot": { "style": "terminal", "placement": "caret", "position": "top" } },
  "themes": { "catppuccin": { "material": "soft" } }
}
```

<details>
<summary><b>All settings, ranges and defaults</b></summary>

| Key | Default | Values |
|---|---|---|
| `style` | `dynamic` | `dynamic`, `classic`, `minimal`, `typography`, `micro`, `keycap`, `underline`, `status`, `dot`, `terminal`, `split`, `island`, `floatingText`, `edge`, `ring`, `stack`, `hud`, `cursorTag`, `keyboardMini` |
| `placement`, `freeX`, `freeY` | `grid`, `50`, `50` | `grid`, `free`, `pointer`, `caret`, `adaptive`, `window`; 0–100%, four decimal places |
| `snap`, `respectBar`, `avoidDock`, `avoidOsd` | `true` | Guides and system panel clearance |
| `followPointer`, `avoidPointer`, `avoidNotices` | `false` | Follow the pointer, avoid pointer or notifications |
| `caretFallback` | `pointer` | `pointer`, `recent`, `grid`, `free`, `hide` |
| `autoCheck` | `false` | Check for stable releases on opening Settings at most once a day |
| `side`, `pointerGap` | `auto`, `14` | `auto`, `above`, `below`, `left`, `right`; 0–96 |
| `zones` | `[]` | Up to eight `{x,y,w,h}` percentage rectangles, minimum width and height 1% |
| `customLook`, `backgroundColor`, `textColor`, `accentColor`, `borderColor` | `false`, theme colors | `#RRGGBB` |
| `opacity`, `outlineWidth`, `cornerSize` | `100`, `1`, `10` | 10–100%, 0–6, 0–48 |
| `paddingSize`, `textSize`, `iconSize` | `100` | 40–200%, 75–150%, 60–160% |
| `enterEffect`, `exitEffect`, `direction` | `auto` | `auto`, `slide`, `zoom`, `fade`; direction `auto`, `up`, `down`, `left`, `right` |
| `zoom`, `travel` | `3`, `10` | 0–20%, 0–64 |
| `easing`, `x1`, `y1`, `x2`, `y2` | `standard`, `20`, `80`, `30`, `100` | `standard`, `softCurve`, `linear`, `bezier`; 0–100% |
| `titles`, `glyphs` | `{}` | Code → name up to 32 characters or an icon from the panel |
| `userPresets`, `themes` | `{}` | Name → snapshot; presets can include `presetIcon` |
| `hidden` | `false` | Hide the card in a profile |
| `scrollLock`, `insertMode`, `keyboardConnected`, `keyboardDisconnected` | `false` | Extra events |
| `keyboardBattery`, `mouseBattery`, `batteryThreshold` | `false`, `false`, `20` | Warnings, threshold 5–90% |
| `soundEnabled`, `differentOff`, `volume` | `false`, `false`, `20` | Sound, separate off sound and volume 0–100% |
| `layoutSound`, `capsSound`, `numSound`, `offSound` | `click`, `key`, `pop`, `click` | `click`, `key`, `pop`, `beep`, `custom`, `silent` |
| `customSound` | `custom.wav` | WAV filename only |
| `settingsLanguage` | `ru` | `ru`, `en` — settings panel only |
| `uiLanguage` | `system` | `system`, `ru`, `en` — OSD and its preview |
| `combineLayout`, `rowMotion` | `true` | Group layouts with lock notifications, animate rows |
| `smoothResize`, `fadeNames` | `true` | Animate width and crossfade language names |
| `material` | `system` | `system`, `solid`, `glass`, `soft`, `accent` |
| `size` | `100` | 75–150% |
| `position` | `bottom-right` | `top-left`, `top`, `top-right`, `left`, `center`, `right`, `bottom-left`, `bottom`, `bottom-right` |
| `margin` | `20` | Shared margin, 0–96 |
| `marginX`, `marginY` | `margin` | Per-axis spacing, 0–96 |
| `activeMonitorOnly` | `true` | Single output or all |
| `monitor` | `""` | Output name from `hyprctl monitors`, empty for automatic |
| `avoidOverlaps` | `true` | Extra clearance for recognized layers |
| `showIcon`, `showLabel` | `true` | Keyboard icon and Classic caption |
| `showAllLayouts` | `true` | Set to `false` for the active code only |
| `maxVisibleLayouts` | `4` | 1–4; above this limit show only the active code |
| `followSystemCorners` | `true` | `false` uses a base radius of 10 |
| `motion` | `liquid` | `liquid`, `slide`, `roll`, `fade` |
| `displayDuration` | `900` | 250–10000 ms before fade-out |
| `animationIn`, `animationSwitch`, `animationOut` | `170`, `190`, `110` | 0–280 ms |
| `animationsEnabled`, `adaptiveSpeed`, `adaptiveTimer` | `true` | Motion, speed and time adjustments |
| `progress` | `false` | Countdown line |
| `smart`, `showOnStartup` | `false` | Automatic profiles and initial display for multiple layouts |
| `fullscreen`, `games` | `inherit` | `inherit` (Auto), `micro`, `hide` |
| `capsLock`, `numLock` | `true` | Notifications require the bindings above |
| `lockColors`, `combineLocks` | `true` | Separate accent colors and a combined card |
| `layoutLocks` | `false` | Active lock icons on layout changes |
| `lockDuration` | `1200` | Lock display time, 250–10000 ms |
| `aliases` | `{}` | Original code → 1–5 characters without whitespace or angle brackets |
| `colors` | `{}` | Original code → `#RRGGBB` |
| `profiles` | `{}` | Case-insensitive app ID → settings, style or `hide` |
| `screens` | `{}` | Output name → local appearance and placement |

</details>

In the **⋯** menu, **Export settings** overwrites `~/.config/omarchy/osd.language_nt.export.json` with the current settings. **Import settings** validates that file and replaces the current settings. **Reset settings** restores defaults. Both import and reset open a confirmation dialog with Cancel selected by default. Invalid edits leave the last valid settings in memory. Fix the reported field or reset the configuration.

<a id="ipc"></a>
## IPC and troubleshooting

```sh
omarchy-shell osd.language_nt settings          # open settings
omarchy-shell osd.language_nt convert           # open a copy of the selection if enabled
omarchy-shell osd.language_nt preview           # show the actual layout
omarchy-shell osd.language_nt demo              # demonstrate the next code
omarchy-shell osd.language_nt previewLock caps  # Caps Lock example
omarchy-shell osd.language_nt previewLock num   # Num Lock example
omarchy-shell osd.language_nt scrollLock        # read the Scroll Lock LED
omarchy-shell osd.language_nt insertMode true   # report overwrite mode; false for insert
omarchy-shell osd.language_nt close             # dismiss settings and OSD
omarchy-shell osd.language_nt preset balanced   # balanced | original | focus | subtle
omarchy-shell osd.language_nt exportConfig      # write the export file
omarchy-shell osd.language_nt importConfig      # import without a UI prompt
omarchy-shell osd.language_nt refresh           # read devices again
omarchy-shell osd.language_nt status | jq       # diagnostics
```

**About → Copy diagnostics** provides a report without application or device names. IPC reports `version`, `theme`, `placement` and `caretAvailable` (whether a caret point is available). `selected` is zero-based. `labels` lists codes before aliases. `cacheHits` counts recognized events, `deviceReads` counts device queries, `sequence` counts shows and `error` reports configuration issues. `caps` and `num` are the latest readings from the selected keyboard. `lockKind` identifies the most recent visible lock key, `combined` indicates multiple rows, `rows` lists them oldest first and `previewing` identifies a demo.

- **Target not found:** check `omarchy plugin list` and enable the plugin. If the status fields still look like the old version after updating, restart the shell.
- **Preview works but switches are silent:** check layouts, `profiles`, game and fullscreen rules. Try `refresh` after changing keyboards.
- **Only one code:** check the style, `motion`, `showAllLayouts` and layout limit. Dynamic intentionally starts collapsed.

## Compatibility and development

| Environment | Status |
|---|---|
| Omarchy 4.6.3, Hyprland 0.57.2, Quickshell 0.3.2, 125% scaling | Tested locally |
| Other Omarchy Shell versions | Require compatible plugin, `qs.Commons` and `qs.Ui` APIs |
| Older Waybar-only configurations | Unsupported |

The service runs inside `omarchy-shell`. `xkbcli` supplies names on startup. Known `activelayout` events use a cache. Device changes, ambiguous events and lock-key signals trigger reconciliation via `hyprctl`. Omarchy's `InputMethodState` supplies Fcitx state.

**Dependencies.** The core indicator uses Omarchy Shell, Quickshell and `hyprctl`. Git is required for repository installation. Optional components:

- Python 3 for pointer and caret tracking, Scroll Lock, release checks, diagnostics, preset sharing and text conversion. Conversion also requires `libxkbcommon`.
- `python-gobject` and `at-spi2-core` for caret, edit and Insert events and selection access. Text correction requires explicit opt-in and a user command.
- `bash`, `jq`, `gcc` with `g++`, `pkgconf` and matching Hyprland headers for the optional native Wayland bridge. Build and load it on demand. An existing build can load when caret mode is active.
- PipeWire's `pw-play` for sounds; UPower for battery warnings.

**License:** [MIT](LICENSE). Maintained by [specSach](https://github.com/specSach). The bar widget builds on [Omarchy](https://github.com/omacom/omarchy)'s keyboard layout integration (MIT, David Heinemeier Hansson).

From the repository root run `node --test`, `python3 -B -m unittest discover -s tests`, `omarchy plugin validate .`, `bash tests/render.sh ru` and `bash tests/render.sh en`. Add an output directory as the second render argument to save the frames. Node is only required for tests.

[Report a bug or suggest a feature](https://github.com/specSach/omarchy-language-switching-notification-plugin/issues/new/choose) · [Releases](https://github.com/specSach/omarchy-language-switching-notification-plugin/releases)
