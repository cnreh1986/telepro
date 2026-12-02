# TelePro

Local-first macOS teleprompter (by FathomKey) that runs from the menu bar and can automatically show a floating script overlay when Zoom or another configured app launches or becomes active.

> Your meeting starts. Your teleprompter is ready. Your notes stay local.

## User guide

Step-by-step how to use TelePro (with screenshots), including how to clear the macOS “malware” / Gatekeeper warning on portable builds:

- **[docs/USER_GUIDE.md](docs/USER_GUIDE.md)** — read on GitHub
- **[docs/USER_GUIDE.docx](docs/USER_GUIDE.docx)** — Word download

That Gatekeeper message is expected for ad-hoc signed source builds (this is just your local code, not notarized yet). Fix: right-click → Open, or `xattr -cr` on the `.app` — details in the guide and [`docs/HOW_TO_RUN.txt`](docs/HOW_TO_RUN.txt).

## Requirements

- macOS 14 or later
- Xcode 15+ / Swift 5.9+ (tested with Xcode 26 / Swift 6.2)

## Build

```bash
./build.sh
```

This runs unit tests, builds a release binary, and produces:

```text
dist/TelePro.app
```

Or step by step:

```bash
swift test
swift build -c release
```

Open `PromptPilot.xcodeproj` in Xcode (synchronized `Sources/` folders + local `PromptPilotCore` package), or:

```bash
xcodebuild -project PromptPilot.xcodeproj -scheme PromptPilot -destination 'platform=macOS' build
xcodebuild -project PromptPilot.xcodeproj -scheme PromptPilot -destination 'platform=macOS' test
```

SwiftPM also builds the same sources:

```bash
swift build
swift test
```

## Install

```bash
cp -R dist/TelePro.app /Applications/
open /Applications/TelePro.app
```

The app is an `LSUIElement` menu-bar utility (no Dock icon). Look for the TelePro logo in the menu bar.

Ad-hoc signing is applied by `build.sh`. For Launch at Login, keep the app in `/Applications`.

### Share with other Macs (copy-paste folder)

```bash
./build.sh
```

That produces a portable folder you can copy to any MacBook (Intel or Apple Silicon, macOS 14+):

```text
deploymentBundle/
  Open TelePro.command
  TelePro.app
  TelePro Toggle.app
  HOW_TO_RUN.txt
  TelePro-macOS.zip
```

On the other Mac, open the folder (or unzip) and double-click **Open TelePro.command** first. That clears the Gatekeeper quarantine so macOS will open TelePro (you may see “Apple could not verify TelePro is free of malware…” if you double-click the app directly — expected for ad-hoc builds). Details are in `deploymentBundle/HOW_TO_RUN.txt`.

Rebuild only the shareable bundle with:

```bash
./scripts/package-deployment-bundle.sh
```

### Desktop start/stop icon

`./build.sh` also creates **TelePro Toggle.app** on your Desktop. Double-click it to start TelePro; double-click again to quit.

Refresh the Desktop icon anytime with:

```bash
./scripts/create-desktop-toggle.sh
```

The portable toggle inside `deploymentBundle/` looks for `TelePro.app` in the same folder first, then `/Applications`.

## Quick start

Full walkthrough with screenshots: [docs/USER_GUIDE.md](docs/USER_GUIDE.md).

1. Open **Settings…** from the menu bar.
2. Create or import a script (TXT / Markdown).
3. Enable a target app under **Applications** (Zoom is enabled by default).
4. Assign the script on the matching **Profiles** row.
5. Turn on **Automatic Activation**.
6. Launch or focus the target app — the overlay appears after the configured delay.

Manual path: **Select Script** → **Show Teleprompter**.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ⌥⌘P | Show / Hide overlay |
| ⌥⌘Space | Play / Pause scrolling |
| ⌥⌘R | Reset scroll |
| ⌥⌘↑ | Increase speed |
| ⌥⌘↓ | Decrease speed |
| Escape | Hide overlay (when overlay is focused) |
| Space | Play / Pause (when overlay is focused) |

Global shortcuts use Carbon hotkeys and do not require Accessibility permission. Escape and Space stay local to the overlay so meeting apps keep those keys.

## Privacy

- Scripts and settings are stored only under `~/Library/Application Support/PromptPilot/`.
- No account, API key, cloud sync, or analytics in the MVP.
- Script text is never written to logs.
- The overlay sets `NSWindow.sharingType = .none` as a **capture-exclusion attempt** on macOS 14+. This is not guaranteed for every screen-share or recording path. See Settings → Privacy for verification steps.

## Architecture

- `PromptPilotCore` — models, detection matching, scrolling engine, persistence
- `PromptPilot` — AppKit menu bar, overlay window, settings UI, hotkeys, NSWorkspace monitoring

## Tests

```bash
swift test
```

Manual checklist: [docs/MANUAL_TEST.md](docs/MANUAL_TEST.md)

## License

Local utility project. Use and modify for your own machine.
