# Language OSD_nt

[Русский](README.ru.md) · [Settings](#settings) · [Releases](https://github.com/specSach/omarchy-language-switching-notification-plugin/releases)

I switch between English and Russian throughout the day. I wanted to see which layout I landed on without looking up at the bar or filling my notification history. This plugin shows a small, click-through indicator in the bottom-right corner of the focused monitor.

![The active key slides between EN and RU. Catppuccin with an English interface on the left, Catppuccin Latte with a Russian interface on the right.](docs/preview.gif)

## Install

Tested on **Omarchy 4.6.3** with Omarchy Shell, Hyprland and Quickshell. Use your existing keyboard shortcut or click the layout widget in the bar.

```sh
omarchy plugin add https://github.com/specSach/omarchy-language-switching-notification-plugin.git --enable
```

Preview the current layout without switching:

```sh
omarchy-shell osd.language_nt preview
```

## How it works

- **One card.** Switching again moves the highlight and restarts the 1.1-second timer. The overlay never takes keyboard focus or intercepts mouse clicks.
- **Your theme.** The card uses Omarchy's popup colors, border, font, corner radius and scaling. It respects the system animation toggle.
- **Your display language.** Changing **Setup → Region → Language** updates the caption live. The 50 included translations are independent of your keyboard layouts. For example, `Layout` becomes `Раскладка`, while `EN` and `RU` stay in keyboard order.
- **Multiple keyboards.** The service listens for Hyprland's `activelayout` events, coalesces device updates and ignores Fcitx's virtual keyboard. It also reads Omarchy's input-method state for composition engines.
- **No polling loop.** It runs inside Omarchy Shell. `xkbcli` supplies the short names once at startup; `hyprctl` reads device state on startup and relevant events. A single XKB layout stays quiet unless you switch input methods.

## Settings

Defaults work without a configuration file. To customize them, create `~/.config/omarchy/osd.language_nt.json` outside the plugin directory. Use just the keys you want to change. For example, to show only the layout buttons for 900 ms:

```json
{
  "showIcon": false,
  "showLabel": false,
  "displayDuration": 900
}
```

| Key | Default | Meaning |
|---|---|---|
| `position` | `"bottom-right"` | `bottom-right`, `bottom-left`, `top-right`, `top-left` |
| `margin` | `20` | Edge spacing before shell scaling, 0–96 |
| `displayDuration` | `1100` | Milliseconds before fade-out, 250–10000 |
| `showIcon` / `showLabel` | `true` | Keyboard icon / localized caption |
| `showAllLayouts` | `true` | Set to `false` for the active code only |
| `maxVisibleLayouts` | `4` | Above this limit (1–4), show only the active code |
| `activeMonitorOnly` | `true` | Set to `false` to show on every monitor |
| `showOnStartup` | `false` | Show the initial reading for multiple layouts |
| `followSystemCorners` | `true` | Set to `false` for a fixed base radius of 10 |
| `animationsEnabled` | `true` | Local motion toggle; system preference takes priority |
| `animationIn` / `animationOut` / `animationSwitch` | `180` / `120` / `160` | Motion durations in milliseconds, 0–280 |

## Manage

```sh
omarchy plugin disable osd.language_nt
omarchy plugin enable osd.language_nt
omarchy plugin update osd.language_nt
omarchy plugin remove osd.language_nt
```

If the indicator doesn't appear, run `omarchy-shell osd.language_nt status` to check the caption, layout codes and selected index (starts at 0). If the target is missing, check `omarchy plugin list` and enable the plugin. After updating, disable and re-enable it if the shell still has an older instance loaded.

## Development

From the repository root, run `node --test` for device selection, XKB names, Fcitx, settings and translations. Run `omarchy plugin validate .` to check the manifest on Omarchy. Node is only needed for tests.

Found a problem? [Open an issue](https://github.com/specSach/omarchy-language-switching-notification-plugin/issues/new) with your Omarchy version, layout order, switch method and expected result.
