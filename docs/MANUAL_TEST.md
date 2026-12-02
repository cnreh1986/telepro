# PromptPilot Manual Test Checklist

Use a real macOS session. Automated tests do not replace these checks.

## Launch and menu bar

- [ ] `./build.sh` succeeds and creates `dist/PromptPilot.app`
- [ ] Opening the app shows a menu-bar icon and no Dock icon
- [ ] Menu lists Show/Hide, Select Script, Start/Pause, Reset, Automatic Activation, Status, Settings, Quit
- [ ] Quit terminates the process cleanly

## Scripts

- [ ] Create, rename, edit, duplicate, and delete a script in Settings
- [ ] Import a `.txt` or `.md` file
- [ ] Export a script and reopen the file in TextEdit
- [ ] Select a script from the menu bar submenu

## Overlay

- [ ] Show Teleprompter displays one floating overlay
- [ ] Drag and resize work; geometry restores after Hide → Show and after relaunch
- [ ] Opacity, font size, and colors from Appearance apply
- [ ] Hover reveals play/pause, speed, reset, and hide controls
- [ ] Showing again while visible updates content instead of opening a second window
- [ ] Overlay does not steal keyboard focus from the frontmost meeting app (`orderFrontRegardless` without `makeKey`)

## Scrolling

- [ ] Start / pause / resume / reset behave correctly
- [ ] Speed changes feel consistent on the display
- [ ] Reading position resumes when the setting is enabled
- [ ] Manual scroll interaction pauses automatic playback

## Detection / automation

- [ ] With Automatic Activation on, launching or activating Zoom shows the overlay after the profile delay
- [ ] Duplicate activation events do not flicker or spawn extra windows
- [ ] Quitting the target app auto-dismisses when enabled
- [ ] Disabled targets never auto-show
- [ ] Google Meet remains disabled / manual-only by default
- [ ] Adding a custom app via the file picker stores its live bundle identifier

## Shortcuts

- [ ] ⌥⌘P toggles the overlay globally
- [ ] ⌥⌘Space / ⌥⌘R / ⌥⌘↑ / ⌥⌘↓ work while another app is focused
- [ ] Escape / Space only affect PromptPilot when the overlay is key
- [ ] Registration failures surface actionable text in Settings → Keyboard Shortcuts

## Privacy

- [ ] Settings → Privacy shows Enabled/Unavailable/Unverified language without promising universal invisibility
- [ ] With a Zoom (or QuickTime) screen share or recording, verify whether the overlay is excluded
- [ ] Confirm script files remain under `~/Library/Application Support/PromptPilot/`

## Stability

- [ ] Leave PromptPilot running for two hours with occasional show/hide and scrolling
- [ ] No crash, no duplicate overlays, idle CPU stays low (Activity Monitor spot check)

## Launch at login

- [ ] Enabling Launch at Login from `/Applications/PromptPilot.app` registers successfully or shows a clear error
