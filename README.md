# Settings

Every setting of an Omarchy desktop in one window: Wi-Fi, Bluetooth, displays, sound, appearance, the bar and dock, power, keyboard and touchpad, default apps, language and region, and what the computer is.

![Settings showing the Wi-Fi & Network page](docs/network.png)

It changes the real system, by running the same `omarchy` commands the Omarchy menu runs, and then reads the setting back, so the window shows what the system answered rather than what was asked for. It follows the Omarchy theme, language, and window rounding live.

## Pages

| Page | What it changes |
| --- | --- |
| Wi-Fi & Network | Wi-Fi on and off, joining, leaving and forgetting networks, Ethernet status, DNS provider |
| Bluetooth | Bluetooth on and off, scanning, pairing, connecting, forgetting devices |
| Displays | Brightness, night light, text size, and each display's resolution, scale and rotation |
| Sound | Output and input device, volume, mute |
| Appearance | Theme, background, font, app icons, window corners and transparency |
| Desktop & Dock | Bar position and background, dock visibility, position and background, default window layout |
| Power & Battery | Power mode, battery charge limit, stay awake, screensaver |
| Keyboard & Touchpad | Keyboard layouts, top row keys, touchpad on and off |
| Default Apps | Web browser, terminal, text editor |
| Language & Region | Language, formats, time zone |
| About | Computer name, Omarchy version and updates, hardware |

A few changes need the administrator's password (DNS, the top row, the time zone, the computer's name, updates). Those open Omarchy's own terminal prompt to finish in, and the page reads the result when the window is back in front.

## Screenshots

Every page, taken on the made-up system in `tests/system`.

| | |
| --- | --- |
| **Wi-Fi & Network**<br>![Wi-Fi & Network](docs/network.png) | **Bluetooth**<br>![Bluetooth](docs/bluetooth.png) |
| **Displays**<br>![Displays](docs/displays.png) | **Sound**<br>![Sound](docs/sound.png) |
| **Appearance**<br>![Appearance](docs/appearance.png) | **Desktop & Dock**<br>![Desktop & Dock](docs/desktop.png) |
| **Power & Battery**<br>![Power & Battery](docs/power.png) | **Keyboard & Touchpad**<br>![Keyboard & Touchpad](docs/keyboard.png) |
| **Default Apps**<br>![Default Apps](docs/apps.png) | **Language & Region**<br>![Language & Region](docs/region.png) |
| **About**<br>![About](docs/about.png) | **On a light theme**<br>![Sound on a light theme](docs/light.png) |

## Shortcuts

| Key | Action |
| --- | --- |
| `↑` `↓` or `K` `J` | Move between pages |
| `/` or `Ctrl+F` | Search the settings |
| `Esc` | Clear the search |
| `R` | Read this page again |
| `?` or `F1` | Show or hide the shortcuts |
| `Q` or `Ctrl+Q` | Quit |

## Building

```sh
bin/build                                 # cmake into build/
bin/test                                  # builds, then runs the tests offscreen
cmake --install build --prefix ~/.local   # puts it in the app launcher
```

It needs `cmake`, a C++ compiler, and Qt 6's base, declarative, and SVG modules, all part of Omarchy.

The tests, and the screenshot above, run against the stand-in commands in `tests/system`, so they never read or change the machine they run on. `OMASETTINGS_SYSTEM=$PWD/tests/system ./build/omasettings` opens the app on that made-up system.

## Layout

- `src/backend.{h,cpp}`: every setting read (a probe) and every change (a named action), and the commands behind them.
- `src/Main.qml`: the window, the sidebar, the search, and the keys.
- `src/*Page.qml`: one file per page.
- `src/Group.qml`, `SettingRow.qml`, `Toggle.qml`, `Segments.qml`, `Choice.qml`, `Slide.qml`, `PillButton.qml`, `Icon.qml`, `Ui.qml`: the parts the pages are made of.
