![Felidbar — Fluid layouts. Adaptive colors.](.github/assets/banner.gif)

<p align="center">
  <a href="https://github.com/amnweb/yasb"><img alt="YASB 3.0" src="https://img.shields.io/badge/YASB-3.0-b4befe?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://www.microsoft.com/windows/windows-11"><img alt="Windows 11" src="https://img.shields.io/badge/Windows-11-89b4fa?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://doc.qt.io/qt-6/qtquick-index.html"><img alt="Qt Quick" src="https://img.shields.io/badge/Qt-Quick-a6e3a1?style=for-the-badge&amp;logo=qt&amp;logoColor=a6e3a1&amp;labelColor=313244"></a>
  <a href="https://m3.material.io/styles/color/dynamic-color/overview"><img alt="Material You" src="https://img.shields.io/badge/Material-You-f5c2e7?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/License-MIT-f9e2af?style=for-the-badge&amp;labelColor=313244"></a>
</p>

**English** · [Português brasileiro](README.pt-BR.md) · [Install](#install) · [Gallery](#gallery) · [Changelog](changelog.json)

Felidbar is a **Windows desktop bar for [YASB 3](https://github.com/amnweb/yasb)**. Start with a 38 px strip, move it to any screen edge, and group the controls you use together. Pick from 24 palettes, follow Windows, or take your colors from your wallpaper.

![Bar details: Classic in Latte and Pills in Tokyo Night](.github/assets/formats.png)

## Install

> **This replaces your entire YASB configuration.** Back up your config folder and any local edits first. Felidbar uses Qt Quick and requires YASB 3, not YASB 2.

Run YASB as a regular Windows user. Check that **Segoe UI Variable**, **Material Symbols Rounded** and Windows PowerShell are available. In a terminal, run:

```powershell
yasbc addons install scartoni.felidbar
```

This installs the latest approved catalog version. For **v2** and its calendar changes, use the manual installation below until v2 is available in the catalog.

**Future updates:** Back up your active `config.yaml`, run `yasbc addons update scartoni.felidbar` and restart YASB. If you customized the bar, check the [layout recovery steps](#recovering-a-layout-after-an-update).

The Control Center cat uses JetBrainsMono NFP when installed. Otherwise, Felidbar draws a vector cat in the active theme.

<details>
<summary>Manual installation and updates</summary>

Download the [main branch ZIP](https://github.com/scartoni/felidbar/archive/refs/heads/main.zip), extract it and stop YASB. Move your old configuration to a safe location. Copy the **contents** of `felidbar-main` into `%USERPROFILE%\.config\yasb\` so `config.yaml` is at the root. Start YASB again.

For an installation managed by YASB, check for a newer version with `yasbc addons update scartoni.felidbar`. For a manual installation, repeat the steps above. Keep your backup until you have checked the new version.

</details>

## Make it yours

New profiles start in English with Catppuccin Mocha, Lavender accents and a top bar in Pills mode. **Skip** keeps any choices you made. To reopen the guide, right-click an empty part of the bar and choose **Getting Started**. Step 3 uses the same controls as **Settings**. For release highlights, choose **What’s New**.

1. **Appearance** — choose colors, adjust popups or add Gallery folders. Gallery starts in `~/Pictures`.
2. **Bar layout** — set the edge, floating margins and format. Classic groups each section on a single surface. Pills lets you link neighboring widgets. On the left and right edges, spacing tightens when height is limited and returns to normal when the widgets fit.
3. **Widgets** — use **Organize** to move or hide widgets, **Group** to link neighbors in Pills mode and **Text** to set labels separately for horizontal and vertical bars. These tabs share a preview until you apply or cancel. **Options** includes Weather, Calendar and Hardware Monitor.
4. **Shortcuts** — customize hotkeys and the screen where launchers open.
5. **General and system** — choose the language, screens and YASB update notifications.

If you skip setup without making changes, Material You stays off and 18 widgets are enabled. Quick Launch is keyboard-only by default (`Alt + Space`). Show its icon under **Settings → Widgets → Options → Quick Launch**. Enable Updates under **Widgets → Organize**. You can also hide Control Center and Power Menu independently.

**New in v2:** Open Control Center to manage Network, Bluetooth, Energy and Monitors. Choose up to ten quick tiles, plus audio controls and a mini player. Click the temperature to open the forecast, or the time and date to open the calendar, holidays and reminders. Select **View forecast** on the weather card to switch views. Right-click the clock to expand the weekday. Hardware Monitor shows CPU, GPU (when available) and RAM. Enable Drives or Network under **Widgets → Organize**.

**Updates** checks Windows Update, Winget and Scoop automatically and appears only when updates are available. Installation is manual. Search Settings for **Winget** to change the check intervals.

![Diagram of the four supported bar positions](.github/assets/edges.gif)

### Applying layout changes

Changing the **edge, margins, widget order or visibility, screens or update checks** edits the active `config.yaml` directly. YASB reloads the bars automatically with file watching enabled. If you disabled file watching, reload YASB after saving. Keep the block-style lists if editing by hand.

### Recovering a layout after an update

**Combined widgets:** If you edit YAML by hand, replace `Notes` and `Todo` with one `NotesAndTasks` entry, and `Weather` and `Clock` with one `Day` entry. With the default YAML, saved layouts migrate automatically, including earlier v2 layouts. Each combined widget stays visible if either of its predecessors was visible.

**Updating from v1:** Bluetooth and Displays are now part of Control Center. If you maintain your own YAML, remove their standalone entries. Use Hardware Monitor for drives. Apply any pending v1 exports before updating. Getting Started resumes an unfinished session and respects Skip and Finish.

Felidbar saves the **applied** layout in `layout.json` in its data folder. When a newer version starts with the unmodified default YAML, it merges your primary bar’s edge, margins, screens (all or primary), update checks, widget positions and visibility with the new defaults. New widgets keep their shipped settings.

Recovery applies automatically to an unchanged default configuration. Back up custom YAML, including extra bars, duplicate widget IDs and custom screen lists, separately.

## Calendar subscriptions (v2)

Click the time and select the calendar icon beside the pin. Name your calendar and paste its **iCal subscription link** (HTTPS or webcal). For Google Calendar, use the secret address in iCal format. For Outlook, use the published ICS link. For iCloud, use a shared calendar link only if you are comfortable with its sharing settings. A web page or sign-in link will not work.

Subscriptions are read-only. The calendar shows events in local time, including common daily, weekly, monthly and yearly recurrences. Select a marked day to see events. **Join** opens supported Google Meet, Teams, Zoom or Webex links. The clock tooltip shows the next event within 31 days. Local reminders stay separate.

Open the calendar or hover over the clock to check for updates (30-minute interval, or 5 minutes after a failure). Use the refresh icon for an immediate check. You can hide or remove individual calendars. The last successful copy remains available offline. Some complex recurrence rules and time zone changes may differ from the provider.

**Privacy:** Treat calendar URLs like passwords. Prefer a variable such as `%WORK_ICAL%` with its full HTTPS URL set in your private YASB `.env`. Direct URLs and cached calendar contents are stored in plain text under `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\Clock`. Keep those files, links and event details out of public reports. Removing a subscription clears its cached content.

The separate `amnweb.agenda` addon is optional. If installed, use its exact ID in `config.yaml`. The widget editor now respects the QML filename declared in its `qmldir` when previewing the disabled addon.

## Gallery

### Widget panels

The v2 screenshots use sample data. Select an image to see it at full size.

**Weather and hourly forecast**

![Current conditions, hourly and seven-day forecasts](.github/assets/forecast.png)

**Notifications and clipboard history**

![Grouped notifications and recently copied items](.github/assets/inbox.png)

**Hardware monitor and volume mixer**

![CPU, GPU, memory, network and disks alongside audio outputs and app volume levels](.github/assets/system.png)

| Calendar | Quick Launch |
| --- | --- |
| ![Calendar with holidays and reminders](.github/assets/calendar.png) | ![Quick Launch with sample search results](.github/assets/launcher.png) |

<details>
<summary>Bar and widget settings</summary>

| Colors | Widget editor |
| --- | --- |
| ![Palette and accent controls](.github/assets/colors.png) | ![Widget order and groups](.github/assets/widgets.png) |
| **Bar layout** | **Widget labels** |
| ![Edge and floating margins](.github/assets/layout.png) | ![Horizontal and vertical labels](.github/assets/labels.png) |
| **Widget groups** | **Weather** |
| ![Link neighboring widgets](.github/assets/groups.png) | ![Location and units](.github/assets/weather.png) |

</details>

**Media** — click the lyrics icon in the upper-right corner or right-click the cover art. Synced lyrics follow the music and keep the current line in focus. Use the back arrow to return. Repeat and shuffle appear when the player supports them.

![Compact player and immersive lyrics with a sample track](.github/assets/media.png)

**Notes and Tasks** — switch tabs in one panel. Notes and tasks keep separate data files. Reopen the panel within ten minutes to continue an unsaved note. Submit new tasks before closing the panel. These examples use demo data.

![Notes and Tasks with sample entries](.github/assets/organizer.png)

**Control Center** — open Customize with the pencil, drag a handle on the left to reorder cards and use the switches on the right to show or hide them. The mini player is still available. Find the on-screen keyboard under Accessibility and open clipboard history with `Alt + Shift + V`.

![Control Center and its customization panel](.github/assets/control-center.png)

<details>
<summary>Accessibility, Focus and Power Menu</summary>

![Accessibility controls and focus modes](.github/assets/controls.png)

![Power Menu with a sample Windows account](.github/assets/power.png)

</details>

<details>
<summary>All 24 palettes · cropped bar previews</summary>

![Felidbar in 24 color schemes](.github/assets/palettes.png)

</details>

<details>
<summary>First run and keyboard shortcuts</summary>

![Language selection](.github/assets/welcome.png)
![Shortcut editor](.github/assets/shortcuts.png)

</details>

| Default shortcut | Action |
| --- | --- |
| `Alt + Space` | Quick Launch |
| `Ctrl + Alt + W` | Wallpaper gallery |
| `Alt + Shift + V` | Clipboard history |

Change conflicts in **Settings → Shortcuts**. Other widgets include the Control Center, calendar and reminders, Bluetooth, displays, audio mixer, media player with synced lyrics, notification history and system tray.

## Optional integrations

| Integration | What it adds |
| --- | --- |
| [Matugen](https://github.com/InioX/matugen) | Material You colors generated from the wallpaper |
| [Komorebi](https://github.com/LGUG2Z/komorebi) | Tiling layout and workspace controls |
| [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) | Extra sensor readings from its local HTTP server on `localhost:8085` |

YASB retrieves the forecast from Open-Meteo for the location you select. The calendar requests national holidays from [Nager.Date](https://date.nager.at/) using the country code from the Windows regional format and the year. It saves each year in `holidays.json` for offline use without expiration. You can turn holidays off in Calendar settings. Opening lyrics queries LRCLIB with track details. Some Windows controls and local storage operations run PowerShell scripts; Bluetooth pairing uses a local C# helper.

## Companion tool

If Felidbar and the Windows taskbar share the bottom edge, [Taskbar Hide (THide)](https://github.com/amnweb/thide) by amnweb lets you hide the Windows taskbar and bring it back from the system tray. THide runs independently of Felidbar. [Optional download](https://github.com/amnweb/thide/releases/latest).

## Troubleshooting

- **Missing icons:** install Material Symbols Rounded and restart YASB. If controls clip at high scaling, reduce pinned tray icons or visible hardware indicators.
- **Missing tray app:** open the tray or right-click its arrow and choose **Refresh tray**. Felidbar requests icons five seconds after startup and on opening the tray at most once per minute. New icons scroll into view without changing the saved order. Ctrl+click or Alt+click to pin or unpin.
- **Layout did not change:** check [file watching](#applying-layout-changes). The Windows taskbar can intercept clicks along a shared edge.
- **Data and updates:** keep `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\` and the clipboard widget's `local.clipboardhistory` folder. Back up unreadable files before trying to repair them.
- **Startup closes unexpectedly:** intermittent native crashes were seen during testing; the cause is unconfirmed. Please [report](https://github.com/scartoni/felidbar/issues/new/choose) your YASB version, steps and redacted log lines. Physical multi-monitor setups still need testing.

## 💜 Credits & inspiration

Created by [scartoni](https://github.com/scartoni), with inspiration from [Catppuccin](https://catppuccin.com/), Material You and [Material 3 Expressive](https://m3.material.io/).

Scartoni maintains Felidbar, with AI-assisted development using OpenCode.

Special thanks to the creators who inspired Felidbar:

- [MrDLingters](https://github.com/MrDLingters) — [Akira](https://github.com/MrDLingters/Akira_YASB), [Shibumi](https://github.com/MrDLingters/Shibumi_YASB), [Okinami](https://github.com/MrDLingters/Okinami_YASB) and [Kirakira](https://github.com/MrDLingters/Kirakira_YASB)
- [SleepyCatHey](https://github.com/SleepyCatHey) — [Ultimate Win11 Setup](https://github.com/SleepyCatHey/Ultimate-Win11-Setup)
- [AshbornXS](https://github.com/AshbornXS) — [Yasbelestia](https://github.com/AshbornXS/yasbelestia)
- [markox92](https://github.com/markox92) — [Orrery](https://github.com/amnweb/yasb-addons/tree/main/configs/markox92/orrery)

Thanks to the [YASB](https://github.com/amnweb/yasb) developers and [addon authors](https://github.com/amnweb/yasb-addons) for sharing their work. See [third-party notices](THIRD_PARTY_NOTICES.md) and the [MIT license](LICENSE).
