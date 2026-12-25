# Settings

Every setting of an Omarchy desktop in one window: Wi-Fi, Bluetooth, displays, sound, appearance, the bar and dock, power, keyboard and touchpad, default apps, language and region, security, and what the computer is.

![Settings showing the Wi-Fi & Network page](docs/network.png)

It changes the real system, by running the same `omarchy` commands the Omarchy menu runs, and then reads the setting back, so the window shows what the system answered rather than what was asked for. It follows the Omarchy theme, language, window rounding, and text size live.

## Install

Settings is for [Omarchy](https://omarchy.org) (Arch Linux with Hyprland). It drives the system through Omarchy's own `omarchy` commands, so it does not work on other desktops.

One line builds it and installs it for your user, with no root needed:

```sh
curl -fsSL https://raw.githubusercontent.com/tanvir-cpp/omasettings/main/install.sh | bash
```

Then open the app launcher (`Super + Space`) and type **Settings**.

To update, run the same line again. To remove it:

```sh
curl -fsSL https://raw.githubusercontent.com/tanvir-cpp/omasettings/main/install.sh | bash -s -- --uninstall
```

Prefer not to pipe a script into a shell? Do what it does by hand:

```sh
git clone https://github.com/tanvir-cpp/omasettings.git
cd omasettings
bin/build
cmake --install build --prefix ~/.local
```

Or install it as a proper Arch package, which `pacman` then tracks and can remove:

```sh
git clone https://github.com/tanvir-cpp/omasettings.git
cd omasettings/packaging
makepkg -si
```

Each [release](https://github.com/tanvir-cpp/omasettings/releases) also carries a prebuilt x86_64 binary. Unpack it over `~/.local`:

```sh
tar -xzf omasettings-v*-x86_64.tar.gz --strip-components=1 -C ~/.local
```

It is built against Arch's current Qt 6, so keep your system updated (`omarchy update`) or build from source instead.

### What your machine needs

- Omarchy 4 or newer; it is written against 4.6.3. Older versions lack some of the commands the pages use; a page whose command is missing shows the setting as unavailable rather than failing.
- Hardware decides what shows up: no battery hides the battery settings, no touchpad or Bluetooth adapter says so, and the brightness slider appears only where the display's brightness can be set.

## Pages

| Page | What it changes |
| --- | --- |
| Wi-Fi & Network | Wi-Fi on and off, joining, leaving and forgetting networks, the Wi-Fi band, a code to share the network, Ethernet status, DNS provider |
| Bluetooth | Bluetooth on and off, scanning, pairing, connecting, forgetting devices |
| Displays | Brightness, night light, text size, and each display's resolution, scale and rotation |
| Sound | Output and input device, volume, mute, speaker tuning |
| Keyboard & Touchpad | Keyboard layouts, input methods, backlight, top row keys, touchpad and touchscreen on and off |
| Power & Battery | Power mode, battery charge limit, stay awake, screensaver |
| Appearance | Theme, background and its intros, font, app icons, window corners, transparency, gaps, animations |
| Desktop & Dock | Bar position and background, dock visibility, position and background, default window layout, square lone windows, do not disturb |
| Default Apps | Web browser, terminal, text editor, coding agent, dictation |
| Language & Region | Language, formats, Chinese, Japanese and Korean letterforms, time zone |
| Security | Password, fingerprint, security key, remote login, SSH agent |
| About | Computer name, Omarchy version, updates and release channel, firmware, hardware |

A few changes need the administrator's password (the top row, most of Security, the computer's name, updates, the release channel, DNS servers of your own). Those open Omarchy's own terminal prompt to finish in, and the page reads the result when the window is back in front.

A change to a display's resolution, scale or rotation is taken back after 15 seconds unless you say to keep it, so a display that goes black comes back by itself.

## Screenshots

Every page, taken on the made-up system in `tests/system`.

| | |
| --- | --- |
| **Wi-Fi & Network**<br>![Wi-Fi & Network](docs/network.png) | **Bluetooth**<br>![Bluetooth](docs/bluetooth.png) |
| **Displays**<br>![Displays](docs/displays.png) | **Sound**<br>![Sound](docs/sound.png) |
| **Keyboard & Touchpad**<br>![Keyboard & Touchpad](docs/keyboard.png) | **Power & Battery**<br>![Power & Battery](docs/power.png) |
| **Appearance**<br>![Appearance](docs/appearance.png) | **Desktop & Dock**<br>![Desktop & Dock](docs/desktop.png) |
| **Default Apps**<br>![Default Apps](docs/apps.png) | **Language & Region**<br>![Language & Region](docs/region.png) |
| **Security**<br>![Security](docs/security.png) | **About**<br>![About](docs/about.png) |
| **On a light theme**<br>![Sound on a light theme](docs/light.png) | **In a narrow window**<br>![Displays in a narrow window](docs/narrow.png) |

## Shortcuts

| Key | Action |
| --- | --- |
| `↑` `↓` or `K` `J` | Move between pages |
| `Tab` | Move between the settings on a page |
| `←` `→` | Pick another choice, or move a slider |
| `Space` or `Return` | Press or switch what is selected |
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
- `src/SettingsPage.qml`, `Group.qml`, `Heading.qml`, `SettingRow.qml`: what a page is laid out with.
- `src/Toggle.qml`, `Segments.qml`, `Choice.qml`, `Field.qml`, `Slide.qml`, `PillButton.qml`, `Value.qml`, `Card.qml`, `CardGrid.qml`: the controls on it.
- `src/Sheet.qml`, `Confirm.qml`: questions over a page.
- `src/Ui.qml`, `Icon.qml`, `FocusRing.qml`: the colors, sizes, icons and keyboard focus they share.
