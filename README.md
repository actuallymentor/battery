# Battery: charge limiter for Apple Silicon MacBooks

<img width="300px" align="right" src="./screenshots/tray.png"/>Keeps a plugged-in MacBook at `80%` (or any limit you pick) to slow battery ageing. Native Swift menu bar app, free and open source. **v2 is a full rewrite**; the old Electron + shell version lives in [`legacy/`](./legacy).

> Does this do anything? [BU-808](https://batteryuniversity.com/article/bu-808-how-to-prolong-lithium-based-batteries): keep it cool, ~80% when plugged in, discharge shallowly.

## Requirements

Apple Silicon, **macOS 14+**. Intel Macs: use [AlDente](https://apphousekitchen.com/).

## Install

| How | |
| --- | --- |
| DMG | Releases page, once the first signed beta is published. Drag `Battery.app` to `/Applications` |
| Homebrew | cask planned, not available yet |

First launch: a setup window opens. **Set up helper** → macOS asks you to switch on *Battery* in *System Settings → General → Login Items & Extensions*. One time, no password prompts afterwards. Coming from v1? Battery offers to remove the old install.

## Use

Menu bar icon: one line with the charge limit switch and a gear. The gear holds the one-off *Charge to 100%* / *Discharge to* / *Calibrate*, *Settings…* and *Quit*. Settings → Charging has the limit slider (charging resumes 5 points below it; raising it charges up to the new limit) and *Allow discharge* (on by default where the Mac supports it). *Open at login* is on by default.
Settings: open at login, menu bar % and icon, low-battery alert (notification, spoken, or both), scheduled top-off every N days, opt-in updates, `battery` in Terminal, uninstall.

## CLI

*Settings → Use `battery` in Terminal* links it to `/usr/local/bin/battery` (app must be in `/Applications`). No sudo, ever: it is a thin client of the root helper.

```
battery status | status_csv
battery maintain 80 | 70-80 | 11.4V [0.1V] [--force-discharge] | stop | recover
battery charge 90 | discharge 50 | calibrate
battery charging on|off | adapter on|off
battery schedule 30          # top off to 100% every 30 days, 0 = off
battery logs 100 | version | uninstall
battery update | reinstall          # point to Battery.app, which owns updates
```

`maintain 70-80`: plugged in inside the band **holds**; charging resumes only below 70 and runs to 80.

## How it limits charging

Picked per Mac by **probing SMC keys, not OS versions** (Apple moved them across 15.8.x / 26.x / 27):

| Backend | Keys | Notes |
| --- | --- | --- |
| SMC inhibit | `CHTE` or `CH0B`/`CH0C` | helper loop + plug/wake events |
| Firmware limit | `bfD0` `bfE0` `bfF0` | firmware enforces it, also asleep. Floor 20% |
| Adapter cut | `CHIE` / `CH0J` / `CH0I` | compatibility mode, uses battery |
| none | | UI says so. It never pretends |

The helper verifies the hardware actually obeys and warns if the Mac keeps charging. macOS 27's native charge limit is not wired up yet. Interplay with Apple's *Optimized Battery Charging*: leave it on or off, but not both a native limit and this at once.

## Privacy and security

- No telemetry. The only network use is Sparkle 2 (EdDSA-signed) and only if you turn updates on or press *Check now*; the update feed is not published yet.
- Root helper = `SMAppService` daemon in the app bundle. In release builds it only accepts XPC callers signed by team `CAWM399GFD` with the app or CLI identifier. It validates every argument itself (maintain >= 10%, discharge >= 5%, schedule 0-90 days), has a fixed command surface, no sudoers, no shell. The app and CLI do not authenticate the helper: it is reached through its launchd Mach name.

## Develop

```
cd macos && swift test                    # core logic, runs anywhere
cd macos && xcodegen && xcodebuild -scheme Battery build      # Debug builds are unsigned
scripts/e2e.sh                            # signed build + CLI/GUI/lifecycle suites on a real Mac (babysit)
scripts/release/                          # tag v* -> tests, signed + notarized dmg, draft release
```

Layout: `macos/Sources/BatteryCore` (pure logic), `App/` SwiftUI, `Daemon/` root helper + SMC, `CLI/`, `Shared/` XPC. Ad-hoc dev builds invalidate the `SMAppService` approval on every rebuild; load the daemon with a plain launchd plist while iterating.

## FAQ

**Not working on my Mac?** Settings → Helper shows the charge-control backend and the SMC keys found; `battery logs 100` shows what the helper did. Open an issue with both.

**vs Optimized Charging?** That's ML-timed and per-Apple. This is explicit: you choose the limit.

Support: PRs welcome ([help wanted](https://github.com/actuallymentor/battery/labels/help%20wanted%20%28PR%20welcome%29)), issues, or [a tweet](https://twitter.com/actuallymentor).
