<p align="center"><img src="Assets/Logo.png" width="128" alt="Never Sleep"></p>

# Never Sleep

Keeps this Mac's screen on. Always. Whatever is or isn't running.

| On | Off |
|---|---|
| ![Awake](Docs/panel-on-light.png) | ![Off](Docs/panel-off-dark.png) |

## Use it

You need a Mac on macOS 14 or newer and the Xcode command line tools (`xcode-select --install`).

```sh
git clone https://github.com/whoisjaso/never-sleep.git
cd never-sleep
./install.sh
```

No sudo, no account, nothing leaves your Mac. That builds the app, puts it in `~/Applications`, turns it on and adds an eye to the menu bar. Click the eye for the panel. One switch.

- **Eye filled**: the screen is held on.
- **Eye crossed out**: the screen sleeps as usual.

`./uninstall.sh` removes everything and gives the screen back to the normal macOS settings.

## How it works

Two parts, so the screen stays on even when the menu is closed.

| Part | What it is | Job |
|---|---|---|
| Engine | launchd agent `com.neversleep.engine` running `caffeinate -d -i -m -s` | Holds the screen and the Mac awake. Starts at login. launchd restarts it if it dies. |
| Menu | `Never Sleep.app` (SwiftUI menu bar app) | Shows the state, flips the switch. Quitting it leaves the engine running. |

The panel reads the truth from macOS (the power manager's sleep assertions), not from its own memory. If it says "Held on", macOS says so too.

Same controls from a terminal:

```sh
BIN="$HOME/Applications/Never Sleep.app/Contents/MacOS/NeverSleep"
"$BIN" --status
"$BIN" --on
"$BIN" --off
```

## What it cannot do

- **Closing the lid** turns the built-in screen off. Keep it open.
- **Locking or sleeping by hand** (Apple menu, hot corner, power button) still works.
- **Before login** after a restart the engine isn't running yet.

## Build

Needs the Xcode command line tools, nothing else. macOS 14 or newer.

```sh
./build.sh                 # build/Never Sleep.app
./Scripts/make_icon.sh     # only when the logo changes
```

The logo concept is `Assets/icon-source.png`. `Scripts/make_icon.swift` redraws it as exact geometry on the macOS icon shape.

## License

MIT. The panel uses [Manrope](https://github.com/sharanda/manrope), bundled under the SIL Open Font License (`Assets/Fonts/OFL.txt`).
