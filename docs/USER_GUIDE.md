# TelePro user guide

Word version: [USER_GUIDE.docx](USER_GUIDE.docx)

TelePro is a menu-bar teleprompter for macOS. Your scripts stay on this Mac. There is no Dock icon — look for the TelePro logo in the menu bar.

## 1. Install and open

- **App Store / preview build:** open `appStore/TelePro.app`, or copy it to `/Applications`.
- **Portable build:** use `deploymentBundle/Open TelePro.command`, then open `TelePro.app`.
- **From source (this repo):** build with `./build.sh`, then open `dist/TelePro.app` (or the portable folder under `deploymentBundle/`).

After launch, click the TelePro icon in the menu bar:

![TelePro menu bar menu](images/user-guide/01-menu-bar.png)

*Menu bar menu — show the teleprompter, pick a script, or open Settings.*

## 2. First launch

The first time TelePro runs, **Settings** opens so you can see the app is running. Later you can open it anytime with **Settings…** (⌘,).

![Settings General](images/user-guide/02-settings-general.png)

*General — turn on Automatic activation when you want the overlay to appear with Zoom or another app.*

## 3. Create a script

1. Open **Settings…** → **Scripts**.
2. Click **Create** (or **Import…** for a TXT / Markdown file).
3. Give it a title and paste your talking points.

![Scripts editor](images/user-guide/03-settings-scripts.png)

*Scripts — create or import talking points, then select the script from the menu bar.*

## 4. Show the teleprompter

1. Menu bar → **Select Script** → choose your script.
2. Menu bar → **Show Teleprompter** (or press **⌥⌘P**).
3. Hover the overlay for play / pause, speed, and hide controls.
4. Drag the window to place it; drag the corner to resize.

![Teleprompter overlay](images/user-guide/04-overlay.png)

*Floating overlay — large text over your desktop; hover to reveal controls.*

## 5. Auto-show with Zoom

1. **Settings → Applications** — leave **Zoom** enabled (it is on by default).

![Applications](images/user-guide/05-settings-applications.png)

*Applications — enable Zoom (or Teams). Meet stays manual-only by default.*

2. **Settings → Profiles** — on the **Zoom** row, set **Default script** to the script you created.

![Profiles](images/user-guide/06-settings-profiles.png)

*Profiles — assign a default script and activation delay per app.*

3. Turn on **Automatic Activation** (menu bar checkmark, or Settings → General).
4. Launch or focus Zoom — the overlay appears after the profile delay.

Manual path anytime: **Select Script** → **Show Teleprompter**.

## 6. Shortcuts

| Shortcut | Action |
|---|---|
| ⌥⌘P | Show / Hide overlay |
| ⌥⌘Space | Play / Pause scrolling |
| ⌥⌘R | Reset scroll |
| ⌥⌘↑ | Increase speed |
| ⌥⌘↓ | Decrease speed |
| Escape | Hide overlay (when overlay is focused) |
| Space | Play / Pause (when overlay is focused) |

Global shortcuts work while another app is focused. Escape and Space only affect TelePro when the overlay has keyboard focus, so meeting apps keep those keys.

## 7. “Apple could not verify TelePro is free of malware”

This warning is **normal** for portable or source-built copies. TelePro is local code, ad-hoc signed, and not Apple-notarized until a Mac App Store / Developer ID release. Gatekeeper is blocking an unsigned download path — not reporting real malware.

**Fix once per Mac (pick one):**

1. **Preferred:** double-click `Open TelePro.command` in the portable folder (clears quarantine and launches).
2. **Option A:** Right-click `TelePro.app` → **Open** → **Open**.
3. **Option B (Terminal):** clear the quarantine attributes, then open the app:

```bash
xattr -cr "/path/to/this/folder/TelePro.app"
xattr -cr "/path/to/this/folder/TelePro Toggle.app"
```

Then double-click `TelePro.app`. Replace `/path/to/this/folder` with the real folder path.

You usually only need this once after copying the app to a new Mac. Full portable notes: [`HOW_TO_RUN.txt`](HOW_TO_RUN.txt).

## 8. Privacy

- Scripts and settings stay on this Mac (sandboxed App Store builds use the app container; portable builds use `~/Library/Application Support/PromptPilot/`).
- No account, cloud sync, or analytics.
- The overlay tries to stay out of screen sharing on macOS 14+ (`NSWindow.sharingType = .none`). That is best-effort — verify in Settings → Privacy and with a real share if you need exclusion.

## Need more?

- Word download: [USER_GUIDE.docx](USER_GUIDE.docx)
- Manual QA checklist: [MANUAL_TEST.md](MANUAL_TEST.md)
- Mac App Store / TestFlight publishing: [../appStore/MAC_APP_STORE.md](../appStore/MAC_APP_STORE.md)
