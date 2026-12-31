# Language OSD_nt

[Русский](README.md) · **English** · [Install](#install) · [Settings](#settings) · [Configuration](#config) · [IPC](#ipc) · [Changelog](CHANGELOG.md)

I switch between English and Russian throughout the day. I wanted to see the result as I typed, without looking up at the bar. This Omarchy Shell plugin shows a small, click-through keyboard indicator at the bottom right of the focused monitor.

![Five styles showing English and Russian keyboard layouts](docs/styles-en.gif)

The animation compares all five styles. On the desktop you get a single card. Switching again updates it in place, without stealing focus or adding entries to notification history.

<a id="install"></a>
## Install

Use an Omarchy release with Quickshell plugin support. If needed, first configure your layouts under **Setup → Keyboard → Keyboard Inputs**. Keep using your existing shortcut or click the layout widget in the bar.

```sh
omarchy plugin add https://github.com/specSach/omarchy-language-switching-notification-plugin.git --enable
```

Run `omarchy-shell osd.language_nt preview` to check the current layout. A single XKB layout stays quiet unless you switch input methods or use the optional lock-key integration.

**Already installed?** Update the existing installation:

```sh
omarchy plugin update osd.language_nt
omarchy restart shell
```

Quickshell can keep the previous service in memory across updates. Restarting the shell once loads the new code. Existing configuration keys remain supported. Select **Original** to restore the previous appearance and timing.

**Upgrading from 1.3.0:** if you use Caps Lock and Num Lock notifications, add the two [release bindings](#integration) with `release = true`. Updates do not overwrite your `bindings.lua`.

```sh
omarchy plugin disable osd.language_nt
omarchy plugin enable osd.language_nt
omarchy plugin list
omarchy plugin remove osd.language_nt
```

<a id="settings"></a>
## Settings

```sh
omarchy-shell osd.language_nt settings
```

With the optional [menu entry](#integration), use **Setup → Keyboard → Language OSD_nt**.

<img src="docs/settings-en.png" width="810" alt="Settings with sidebar navigation, a pinned preview and appearance controls">

**RU / EN** next to **Preview** (Просмотр) changes only the settings panel. Select **EN** on any tab to switch the panel from the default Russian to English. The choice is saved automatically. Use `Tab` to focus the switch and `←` / `→` to change the language. The OSD and its preview keep their own language.

Choose **Layout**, **Caps** or **Num** below the sample. Click again to cycle through layouts or toggle a simulated lock. Click Layout followed by Caps to see a combined notification. **Preview** also displays a demo on the selected screen. These actions never change your actual input or lock keys.

The preview stays in view as you scroll. Changes save automatically. Click the status at the bottom of the sidebar for details. On narrow screens the sidebar collapses to icons with tooltips.

| Inside the panel | Action |
|---|---|
| `Ctrl+1` … `Ctrl+5` | Appearance, Position, Motion, Indicators, Behavior |
| `Ctrl+P` | Preview on the desktop |
| `Tab` / `Shift+Tab` | Next / previous control |
| `↑` / `↓`, `Enter` or `Space` | Navigate sections and lists, select an option |
| `←` / `→` | Adjust a slider or change the panel language |
| `Esc` | Cancel editing, dismiss a list or dialog, or close the panel |

### Appearance

Open **Style** and hover over the thumbnails or use the arrow keys to preview a style before applying it. Press `Enter` to commit or `Esc` to cancel. The preset reads **Custom** if your settings no longer match any preset.

![Previewing a style before saving it](docs/picker-en.gif)

The panel hides irrelevant controls without clearing their values. For example, the caption toggle is only visible in Classic. Find system corners under **Advanced**.

| Style | Behavior |
|---|---|
| Dynamic | Icon and active code. Switch again within 520 ms to unfold the other layouts. The card folds back before fading. |
| Classic | Icon, localized caption and sliding selection. |
| Minimal | Icon and layout codes without the caption. |
| Typography | Larger code and the language name translated into the display language. |
| Micro | Only the active code. |

Presets change a set of appearance and timing options. **Balanced** pairs Dynamic with Liquid, **Subtle** pairs Minimal with Slide, **Focus** pairs Micro with Roll and **Original** pairs Classic with Slide. They preserve your placement, profiles and custom codes.

**Materials:** System uses Omarchy's popup surface, Solid makes it opaque, Glass adds translucency, Soft tints the background and Accent uses the highlight color as the background. Glass blur depends on your Hyprland rules. Theme colors, fonts, scale, borders and corner radius follow Omarchy.

**Indicator language:** the OSD and its preview follow **Setup → Region → Language** by default (50 locales). Choose **Русский** or **English** to override the system language. Existing `uiLanguage` preferences from 1.4.0 still apply to the indicator. Keyboard layouts are unaffected.

![Classic in Catppuccin and Catppuccin Latte](docs/preview.gif)

### Position

Use the mouse or arrow keys to pick one of nine positions on the [monitor diagram](docs/position-en.png). Corners use both margins, side centers use the margin for their edge, and the center stays centered. Margins are measured before shell scaling.

With **Only one monitor** enabled, Auto follows the focused screen at the time of the event. Choose a specific connector to pin the card. Disconnecting it falls back to the focused output. Disable the toggle to show on every monitor.

The bar's reserved space is respected. Overlap avoidance adds room for the dock using Omarchy's sizing rules, recognized edge keyboards and the stock bottom-center OSD. Unrecognized third-party overlays may need manual margins.

### Motion

Click the number next to a slider, type an exact value and press `Enter`. Expand **Transition times** to adjust enter, switch and exit timings. **Additional effects** contains row motion, crossfading language names and the countdown line.

![Transitions between Caps Lock, layout and Num Lock](docs/motion-en.gif)

Switch layouts while a lock notification is visible or press a lock key right after a layout change. The same card grows in place, always ordered layout, Caps Lock, Num Lock. The latest change is emphasized. Each row expires independently. Typography reserves space for the widest language name before switching, so the complete name fits even mid-transition.

The **Motion** tab has separate controls for combining layouts with locks, animating rows, resizing the card and fading language names. **Indicators → Combine notifications** controls whether the two lock keys share a card. To try it without changing keyboard state, run `omarchy-shell osd.language_nt previewLock caps`, `omarchy-shell osd.language_nt demo` and `omarchy-shell osd.language_nt previewLock num` in quick succession.

- **Liquid** stretches the leading edge before the trailing edge catches up. **Slide** moves the selection as one piece.
- **Roll** displays a single code with a vertical transition. **Fade** uses opacity instead of an entrance slide.
- With **adaptive display time** and the default 900 ms base, Micro lasts about 650 ms, other single changes 900 ms, the second quick change 1100 ms, and further changes 1400 ms. Turn the option off for fixed timing.
- **Adaptive speed** shortens travel on repeated switches and skips the transition from the fifth quick change. Omarchy's animation toggle takes precedence. The countdown line is optional and off by default.

### Behavior

Smart profiles select Minimal for supported terminals and editors, Dynamic for Telegram and common browsers, and Micro for games and fullscreen windows. Fullscreen Impress presentations hide the card. Detection is based on window IDs and cannot identify every application.

Choose Auto, Micro or Hide independently for games and fullscreen apps. Priority: exact `profiles` entry → game rule → fullscreen rule → smart profile → global style. To check a window's ID, use `hyprctl -j activewindow | jq -r '.class'`.

### Indicators

<img src="docs/locks-en.png" width="400" alt="Caps Lock arrow, Num Lock digits and a combined notification">

Caps Lock uses ⇪ and the theme's warning color, Num Lock uses `123` and the accent color. Inactive states are muted. Both the key name and ON/OFF label remain readable in monochrome themes.

- In [Indicators](docs/indicators-en.png), enable either notification independently, choose separate colors and adjust display time from 250 ms to 10 seconds. The default is 1.2 seconds.
- Press both keys in quick succession on the same keyboard to see two rows. The last changed key appears in bold. Turn off **Combine notifications** to show only the latest change.
- Optionally show active lock icons on layout changes. This is off by default.
- The **▷** buttons next to Caps Lock and Num Lock work even with notifications disabled. Click again before the card disappears to preview the opposite state. Previews never change keyboard state.

<a id="integration"></a>
## Optional integration

**Menu.** Merge this entry into `~/.config/omarchy/extensions/omarchy-menu.jsonc`, keeping any existing entries:

```json
{
  "setup.keyboard.language_nt": {
    "icon": "󰌌",
    "label": "Language OSD_nt",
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

<details>
<summary><b>All settings, ranges and defaults</b></summary>

| Key | Default | Values |
|---|---|---|
| `style` | `dynamic` | `dynamic`, `classic`, `minimal`, `typography`, `micro` |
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
| `profiles` | `{}` | Case-insensitive app ID → style or `hide` |
| `screens` | `{}` | Output name → local appearance and placement |

</details>

In the **⋯** menu, **Export settings** overwrites `~/.config/omarchy/osd.language_nt.export.json` with the current settings. **Import settings** validates that file and replaces the current settings. **Reset settings** restores defaults. Both import and reset open a confirmation dialog with Cancel selected by default. Invalid edits leave the last valid settings in memory. Fix the reported field or reset the configuration.

<a id="ipc"></a>
## IPC and troubleshooting

```sh
omarchy-shell osd.language_nt settings          # open settings
omarchy-shell osd.language_nt preview           # show the actual layout
omarchy-shell osd.language_nt demo              # demonstrate the next code
omarchy-shell osd.language_nt previewLock caps  # Caps Lock example
omarchy-shell osd.language_nt previewLock num   # Num Lock example
omarchy-shell osd.language_nt close             # dismiss settings and OSD
omarchy-shell osd.language_nt preset balanced   # balanced | original | focus | subtle
omarchy-shell osd.language_nt exportConfig      # write the export file
omarchy-shell osd.language_nt importConfig      # import without a UI prompt
omarchy-shell osd.language_nt refresh           # read devices again
omarchy-shell osd.language_nt status | jq       # diagnostics
```

`selected` is zero-based. `labels` lists codes before aliases. `cacheHits` counts recognized events, `deviceReads` counts device queries, `sequence` counts shows and `error` reports configuration issues. Counters belong to this plugin only. `caps` and `num` are the latest readings from the selected keyboard. `lockKind` identifies the most recent visible lock key, `combined` indicates multiple rows, `rows` lists them oldest first and `previewing` identifies a demo.

- **Target not found:** check `omarchy plugin list` and enable the plugin. If the status fields still look like the old version after updating, restart the shell.
- **Preview works but switches are silent:** check layouts, `profiles`, game and fullscreen rules. Try `refresh` after changing keyboards.
- **Only one code:** check the style, `motion`, `showAllLayouts` and layout limit. Dynamic intentionally starts collapsed.

## Compatibility and development

| Environment | Status |
|---|---|
| Omarchy 4.6.3, Hyprland 0.57.2, Quickshell 0.3.2, 125% scaling | Tested locally |
| Other Omarchy Shell versions | Require compatible plugin, `qs.Commons` and `qs.Ui` APIs |
| Older Waybar-only configurations | Unsupported |

The service runs inside `omarchy-shell`. `xkbcli` supplies names on startup. Known `activelayout` events use a cache. Device changes, ambiguous events and lock-key signals trigger reconciliation via `hyprctl`. Omarchy's `InputMethodState` supplies Fcitx state. No polling loop or extra daemon.

From the repository root run `node --test`, `omarchy plugin validate .`, `bash tests/render.sh ru` and `bash tests/render.sh en`. Add an output directory as the second render argument to save the frames. Node is only required for tests.

[Report a bug or suggest a feature](https://github.com/specSach/omarchy-language-switching-notification-plugin/issues/new/choose) · [Releases](https://github.com/specSach/omarchy-language-switching-notification-plugin/releases)
