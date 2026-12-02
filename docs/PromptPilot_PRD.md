# PromptPilot — Local macOS Teleprompter
## Product Requirements Document (PRD)

**Version:** 1.0  
**Status:** MVP specification  
**Platform:** macOS  
**Product type:** Local-first native desktop utility

---

## 1. Product Overview

PromptPilot is a native macOS teleprompter that runs quietly from the menu bar and automatically displays a floating script overlay when the user launches or activates a configured meeting, recording, or presentation application.

The product helps professionals deliver presentations, interviews, demos, webinars, and recorded videos with less cognitive load and improved camera eye contact.

### Product principle

> Your meeting starts. Your teleprompter is ready. Your notes stay local.

### Primary value proposition

- Automatically prepare a teleprompter when a supported app is detected.
- Display scripts in a discreet, floating, configurable overlay.
- Control reading and scrolling without interrupting the meeting.
- Keep scripts and preferences on the user's Mac.

---

## 2. Problem Statement

People frequently refer to notes while speaking on video calls. Switching between documents and meeting windows can lead to:

- Reduced eye contact with the camera
- Interrupted speaking flow
- Increased cognitive load
- Forgotten talking points
- Repeated manual setup before meetings
- Risk of accidentally sharing private notes

PromptPilot reduces this friction by making the teleprompter available automatically and consistently.

---

## 3. Goals and Success Criteria

### Product goals

1. Detect configured applications using native macOS lifecycle events.
2. Automatically show the correct script when a target app launches or becomes active.
3. Provide a reliable, floating, resizable teleprompter.
4. Support smooth automatic and manual scrolling.
5. Support app-specific profiles and scripts.
6. Operate offline without an account or cloud service.
7. Keep script content local.
8. Attempt to exclude the overlay from supported screen-capture paths, while clearly communicating limitations.

### MVP success criteria

- Target application detection works for configured apps.
- Only one overlay window is created.
- Activation is reliable and does not repeatedly flicker.
- Script selection follows the active app profile.
- Scrolling speed is consistent across display refresh rates.
- Settings and window geometry persist after restart.
- The app can run for two hours without crashing during manual validation.
- No script content is transmitted or included in logs.

---

## 4. Target Users

| Segment | Primary use |
|---|---|
| Product leaders and executives | Strategy presentations and business reviews |
| Founders | Investor pitches and product demos |
| Consultants | Client presentations and workshops |
| Trainers and educators | Webinars and recorded lessons |
| Content creators | Loom videos and tutorials |
| Job candidates | Interviews and leadership conversations |
| Sales professionals | Discovery calls and product demonstrations |

---

## 5. Scope

### In scope — MVP

- Native macOS menu bar utility
- Application launch and activation detection
- Configurable application registry
- Automatic overlay activation
- Manual overlay activation
- Floating, draggable, resizable overlay
- Script library and editor
- TXT and Markdown import/export
- Application profiles
- Automatic and manual scrolling
- Playback and speed controls
- Keyboard shortcuts
- Local persistence
- Startup at login
- Privacy settings and capture-exclusion attempt
- Unit tests and build documentation

### Out of scope — MVP

- Cloud synchronization
- User accounts
- AI script generation
- Meeting transcription
- Meeting audio/video recording
- Participant detection
- Calendar integration
- Voice-synchronized scrolling
- Windows/Linux support
- Guaranteed invisibility across every screen-sharing or capture mechanism
- Reliable browser meeting-state detection without a dedicated integration

---

## 6. User Journeys

### 6.1 Automatic activation

1. User launches PromptPilot.
2. User enables automatic activation.
3. User creates or imports a script.
4. User associates the script with Zoom or another target.
5. User launches or activates the target application.
6. PromptPilot detects the application.
7. PromptPilot resolves the application profile.
8. The configured script appears in the overlay.
9. User presents using playback and scrolling controls.
10. User hides the overlay or the configured dismissal condition occurs.

### 6.2 Manual activation

1. User opens the menu bar menu.
2. User selects a script.
3. User chooses **Show Teleprompter**.
4. User positions the overlay.
5. User starts, pauses, or adjusts scrolling.
6. User hides the overlay when finished.

### 6.3 Loom or browser-based recording

For native Loom applications, use application lifecycle detection when available.

For browser-based Loom or Google Meet, browser activation must not be treated as proof that a recording or meeting has started. Browser-specific detection is a future integration unless a reliable, permission-conscious mechanism is implemented.

---

## 7. Functional Requirements

### FR-01 — Menu Bar Application

The application shall:

- Run as a menu bar utility.
- Start without opening a large main window.
- Show a menu bar icon.
- Provide quick access to scripts and settings.
- Display monitoring status.
- Allow the user to quit the application.

Menu actions:

- Show/Hide Teleprompter
- Select Script
- Start/Pause Scrolling
- Reset Scroll
- Automatic Activation On/Off
- Monitoring Status
- Settings
- Quit

### FR-02 — Application Detection

The application shall use `NSWorkspace` to monitor:

- Application launch
- Application activation
- Application termination

It shall:

- Perform an initial scan of running applications at startup.
- Match applications by bundle identifier.
- Support user-configurable targets.
- Handle background launches.
- Debounce repeated activation events.
- Prevent duplicate events from creating duplicate windows.
- Avoid high-frequency polling.
- Handle missing or invalid bundle identifiers safely.

### FR-03 — Application Registry

Each target definition shall contain:

- Stable ID
- Display name
- Bundle identifier
- Enabled state
- Trigger mode
- Default script ID
- Activation delay
- Auto-dismiss preference

The registry shall be centralized rather than scattering bundle identifiers throughout the codebase.

Initial targets:

- Zoom
- Microsoft Teams
- Loom
- Google Meet (browser-aware future integration)
- OBS Studio
- QuickTime Player
- FaceTime

Bundle identifiers must be verified against installed application versions where possible. Users shall be able to add a custom application through a native file picker.

### FR-04 — Activation Rules

Supported trigger modes:

- Application launched
- Application activated
- Launch or activation
- Manual only

Activation settings:

- Automatic activation enabled/disabled
- Activation delay (0–10 seconds)
- Auto-scroll on activation
- Resume previous reading position
- Auto-dismiss
- Hide when target terminates
- Hide when target loses focus

The default behavior shall not steal keyboard focus from the meeting application.

If the overlay is already visible, update its state rather than creating another window.

### FR-05 — Overlay Window

The overlay shall be:

- Always-on-top relative to normal windows
- Draggable
- Resizable
- Translucent
- Configurable in opacity
- Configurable in width and height
- Configurable in font family and size
- Configurable in text and background colors
- Configurable in line spacing and margins
- Configurable in corner radius
- Position- and size-persistent
- Multi-monitor aware

Recommended defaults:

| Setting | Default |
|---|---|
| Width | 650 points |
| Height | 320 points |
| Font size | 32 points |
| Opacity | 88% |
| Background | Dark charcoal |
| Text | Warm white |
| Always on top | Enabled |

Controls should be minimal and appear on hover where practical.

### FR-06 — Screen-Capture Privacy

The application shall attempt to exclude the overlay from supported screen-capture paths using appropriate native macOS window configuration, including evaluation of `NSWindow.sharingType`.

The application shall:

- Expose privacy status in settings.
- Clearly distinguish enabled, unavailable, and unverified states.
- Provide manual verification instructions.
- Avoid claiming universal invisibility.
- Avoid capturing meeting audio, video, or participant content.
- Avoid requesting screen-recording permission unless required by a later feature.

Capture behavior must be tested against actual target applications and sharing modes.

### FR-07 — Script Management

Users shall be able to:

- Create, edit, rename, duplicate, and delete scripts
- Search scripts
- Import TXT and Markdown files
- Export TXT and Markdown files
- Assign scripts to applications
- Set a default script
- Select a script manually

Script metadata:

- ID
- Title
- Content
- Created date
- Updated date
- Associated application IDs
- Default scroll speed
- Preferred font size
- Last reading position

Scripts shall be stored locally. Native file dialogs shall be used for import/export.

### FR-08 — Scrolling

The scrolling engine shall support:

- Start
- Pause
- Resume
- Reset
- Manual scrolling
- Adjustable speed
- Smooth scrolling
- Reading-position persistence

Scrolling shall be time-based, not dependent on a fixed frame rate:

`newPosition = currentPosition + speedPixelsPerSecond × elapsedSeconds`

Speed should remain consistent across different display refresh rates.

### FR-09 — Keyboard Shortcuts

Recommended defaults:

| Shortcut | Action |
|---|---|
| Option + Command + P | Show/Hide overlay |
| Option + Command + Space | Play/Pause |
| Option + Command + R | Reset |
| Option + Command + Up | Increase speed |
| Option + Command + Down | Decrease speed |
| Escape | Hide overlay |
| Space | Play/Pause when overlay is focused |

Shortcuts shall be configurable. Registration failures shall produce actionable feedback. Avoid unnecessary conflicts with macOS and meeting applications.

### FR-10 — Application Profiles

Each profile shall support:

- Application ID
- Default script ID
- Trigger mode
- Activation delay
- Auto-scroll preference
- Scroll speed
- Overlay position
- Overlay dimensions
- Auto-dismiss preference

Users shall be able to customize profiles through settings.

### FR-11 — Settings

Provide settings sections:

- General
- Applications
- Profiles
- Scripts
- Appearance
- Scrolling
- Privacy
- Keyboard Shortcuts

### FR-12 — Startup

Users shall be able to configure:

- Launch at login
- Start minimized
- Automatically monitor configured applications
- Restore last overlay position
- Restore last selected script

### FR-13 — Local Privacy

The MVP shall:

- Store scripts and settings locally.
- Work offline.
- Require no login or API key.
- Send no script content to a server.
- Avoid analytics by default.
- Avoid recording meeting content.
- Avoid logging script text.

---

## 8. Non-Functional Requirements

| Area | Requirement |
|---|---|
| Platform | macOS 14 or later |
| Framework | Swift, SwiftUI, AppKit |
| Performance | Low idle CPU usage; no high-frequency polling |
| Memory | Target below 100 MB idle, then validate through profiling |
| Startup | Quick menu-bar startup |
| Offline | All MVP features available offline |
| Persistence | Data survives restart |
| Security | Request only necessary permissions |
| Privacy | No cloud transmission of scripts |
| Accessibility | Keyboard support and VoiceOver labels |
| Reliability | No duplicate overlay windows or activation loops |
| Packaging | Installable `.app` bundle |
| Distribution | Local build initially; signing can be added later |

---

## 9. Architecture

### Components

1. **Application lifecycle**
   - `PromptPilotApp`
   - `AppDelegate`
   - `ApplicationCoordinator`

2. **Menu bar**
   - `MenuBarController`
   - `MenuBarView`

3. **Detection**
   - `AppDetectionService`
   - `AppRegistry`
   - `DetectionEvent`

4. **Overlay**
   - `OverlayWindow`
   - `OverlayWindowController`
   - `OverlayView`
   - `OverlayViewModel`

5. **Scripts**
   - `Script`
   - `ScriptRepository`
   - `ScriptEditorView`
   - `ScriptImportExport`

6. **Scrolling**
   - `ScrollEngine`
   - `ScrollControls`

7. **Profiles**
   - `AppProfile`
   - `ProfileManager`

8. **Settings**
   - `AppSettings`
   - `SettingsView`

9. **Privacy**
   - `CapturePrivacyManager`

10. **Shortcuts and utilities**
    - `HotkeyManager`
    - `Logger`

### State machine

`IDLE → MONITORING → TARGET_DETECTED → PROFILE_RESOLVED → OVERLAY_VISIBLE → SCROLLING/PAUSED`

The detection service shall publish events. A coordinator shall resolve profiles and control the overlay. Detection code must not directly manipulate SwiftUI views.

---

## 10. Suggested Project Structure

```text
PromptPilot/
├── PromptPilot.xcodeproj
├── Package.swift
├── README.md
├── build.sh
├── Sources/
│   └── PromptPilot/
│       ├── App/
│       ├── MenuBar/
│       ├── Detection/
│       ├── Overlay/
│       ├── Scripts/
│       ├── Scrolling/
│       ├── Profiles/
│       ├── Settings/
│       ├── Privacy/
│       ├── Shortcuts/
│       └── Utilities/
└── Tests/
    ├── AppDetectionServiceTests.swift
    ├── ScrollEngineTests.swift
    ├── ProfileManagerTests.swift
    └── ScriptRepositoryTests.swift
```

Adapt this structure to the existing repository rather than overwriting useful code.

---

## 11. Testing Requirements

Create XCTest coverage for:

### Detection
- Target matching
- Non-target rejection
- Disabled target rejection
- Duplicate-event handling
- Profile resolution
- Trigger configuration

### Scrolling
- Position calculation
- Pause/resume
- Reset
- Speed adjustment
- Boundary behavior

### Scripts
- Create/update/delete
- Import/export
- Persistence

### Profiles
- Default and custom profiles
- Application-to-script mapping
- Missing-profile behavior

### Overlay
- Window lifecycle
- Single-window behavior
- State transitions

Provide a manual test checklist for behavior that requires real macOS applications.

---

## 12. Build and Packaging

Create:

- A valid macOS application target
- Appropriate Info.plist
- App icon or a simple original placeholder
- Build script
- README
- Installation instructions

Use `xcodebuild` if Xcode is available.

If only Swift command-line tools are available, provide a practical Swift Package Manager build path where feasible.

Do not report a successful build or test unless the command actually succeeds.

---

## 13. Implementation Plan

Implement in phases, and build/test after each phase.

### Phase 1 — Foundation
- Inspect repository
- Initialize native project if needed
- Configure app lifecycle
- Implement menu bar utility
- Verify build

### Phase 2 — Detection
- NSWorkspace monitoring
- App registry
- Initial running-app scan
- Detection tests

### Phase 3 — Overlay
- Floating native window
- Drag/resize
- Window persistence
- Overlay controls

### Phase 4 — Scripts
- Script model
- Local repository
- Script editor
- Import/export
- Profile mapping

### Phase 5 — Scrolling
- Time-based engine
- Playback controls
- Speed controls
- Position persistence

### Phase 6 — Automation
- Detection-to-profile workflow
- Automatic overlay activation
- Auto-dismiss
- Duplicate prevention

### Phase 7 — Privacy and shortcuts
- Capture-exclusion attempt
- Privacy status
- Global shortcuts
- Permission handling

### Phase 8 — Quality and packaging
- Unit tests
- Integration tests
- Build verification
- Performance review
- README
- Installation instructions

After each phase:
1. Summarize implementation.
2. List files created or modified.
3. Run relevant tests.
4. Run the build.
5. Report actual results and unresolved issues.
6. Fix errors before continuing.

Do not skip phases.

---

## 14. Acceptance Criteria

The MVP is complete when:

- It is a native macOS application.
- It runs from the menu bar.
- It detects configured applications.
- It displays the overlay automatically when configured.
- It supports local scripts and application profiles.
- It supports smooth scrolling and keyboard shortcuts.
- It persists settings and reading position.
- It works offline.
- It has automated tests and build documentation.
- It does not make unsupported screen-capture privacy guarantees.

---

## 15. Instructions to Cursor Agent

Begin by inspecting the repository and reporting a concise implementation plan.

Then implement Phase 1 immediately.

Do not stop after producing documentation or a plan.

Do not generate every source file in one uncontrolled operation.

Use real native macOS APIs.

Prefer modular, maintainable code.

Do not leave core features as placeholders.

Do not silently ignore compiler errors.

Do not fabricate test results.

When a macOS API limitation exists, explain it and implement the safest practical alternative.

The final deliverable must be a working local macOS teleprompter application—not just a design prototype.

**Start now.**
