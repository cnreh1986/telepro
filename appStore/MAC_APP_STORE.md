# TelePro — Mac App Store & TestFlight guide

This folder holds the Mac App Store preview build, marketing assets, and the steps to publish TelePro on TestFlight and then on the Mac App Store.

**iPadOS is out of scope.** TelePro is a macOS menu-bar AppKit app (Zoom/frontmost-app detection, Carbon global hotkeys, floating overlay over other apps). Those APIs do not exist on iPadOS. An iPad teleprompter would be a separate app that reuses `PromptPilotCore` for scripts and scrolling.

---

## What is in this folder

| Path | Purpose |
|---|---|
| `TelePro.app` | Local **sandboxed** Release preview (ad-hoc signed). Use it to verify sandbox behavior on this Mac. **Not** uploadable to Apple. |
| `metadata/AppIcon-1024.png` | Opaque 1024×1024 marketing icon for App Store Connect (no transparency). |
| `ExportOptions.plist` | Template for `xcodebuild -exportArchive` (`method` = `app-store-connect`). |
| `signing.env.example` | Copy to `signing.env` and set `APPLE_TEAM_ID` after you enroll. |
| `MAC_APP_STORE.md` | This document. |

Build / refresh the preview (and archive when a Team ID is present):

```bash
./scripts/archive-for-app-store.sh
```

The existing `./build.sh` path still produces the portable **unsandboxed** `deploymentBundle/` for copy-to-another-Mac installs. App Store distribution goes through the Xcode project only.

---

## Prerequisites

1. **Apple Developer Program** membership ($99 USD/year) at [developer.apple.com](https://developer.apple.com/programs/).
2. **Xcode 15+** (this project targets macOS 14 / Swift 5.9+).
3. A Mac signed in to that Apple ID under **Xcode → Settings → Accounts**.
4. Public **Support URL** and **Privacy Policy URL** (required by App Store Connect before you can submit). A short privacy policy you can host is at the end of this document.

Until you enroll, `./scripts/archive-for-app-store.sh` still builds `appStore/TelePro.app` for local testing. It skips archive/export when `APPLE_TEAM_ID` is empty.

---

## Data location change (important)

| Build | Scripts & settings location |
|---|---|
| Portable / `deploymentBundle` (unsandboxed) | `~/Library/Application Support/PromptPilot/` |
| App Store / sandboxed preview | `~/Library/Containers/com.promptpilot.app/Data/Library/Application Support/PromptPilot/` |

Sandboxed builds **cannot** read the old folder without entitlements App Review rejects. **Export every script** from the current unsandboxed app (Settings → Scripts → Export) before you switch to the App Store or preview build, then re-import them.

---

## Step 1 — Enroll and accept agreements

1. Join the [Apple Developer Program](https://developer.apple.com/programs/).
2. Open [App Store Connect](https://appstoreconnect.apple.com/) → **Agreements, Tax, and Banking**.
3. Accept the **Paid Applications** / free-app agreements and complete tax and banking forms (required even for free apps).
4. Note your **Team ID** (Membership details on developer.apple.com, or Xcode → Settings → Accounts → Team).

---

## Step 2 — Sign the Xcode project

1. Open `PromptPilot.xcodeproj` in Xcode.
2. Select the **PromptPilot** target → **Signing & Capabilities**.
3. Enable **Automatically manage signing**.
4. Choose your **Team**.
5. Confirm capabilities:
   - **App Sandbox** (on)
   - **User Selected File** = Read/Write
   - **Hardened Runtime** (on)
6. Bundle identifier is `com.promptpilot.app`. Register it for your team when Xcode prompts. If that ID is already taken worldwide, change `PRODUCT_BUNDLE_IDENTIFIER` in the project **and** `CFBundleIdentifier` in `PromptPilot/Info.plist` to a unique value you own (for example `com.yourcompany.telepro`), then rebuild.

Optional for the CLI archive script:

```bash
cp appStore/signing.env.example appStore/signing.env
# Edit signing.env:
APPLE_TEAM_ID=XXXXXXXXXX
```

---

## Step 3 — Create the app record in App Store Connect

1. App Store Connect → **My Apps** → **+** → **New App**.
2. Platforms: **macOS**.
3. Name: **TelePro** (must be unique on the store).
4. Primary language: English (U.S.) or your choice.
5. Bundle ID: select `com.promptpilot.app` (or the ID you registered).
6. SKU: any stable string (for example `telepro-macos`).
7. User Access: Full Access (or as your org prefers).

Then fill the version page:

| Field | Suggested value |
|---|---|
| Category | Productivity |
| Price | Free |
| Age rating | 4+ (answer the questionnaire; TelePro has no objectionable content) |
| Privacy | **Data Not Collected** (local scripts only; no account, analytics, or network) |
| Support URL | Your public support page |
| Privacy Policy URL | Your public privacy policy page |
| Copyright | `2026 FathomKey` |
| Description | Short pitch: local-first menu-bar teleprompter that can show a floating script when Zoom or another app becomes active. |
| Keywords | teleprompter, script, overlay, zoom, meeting, notes |
| What's New | `Initial Mac App Store release.` |

Upload **`appStore/metadata/AppIcon-1024.png`** as the app icon in App Store Connect.

### Screenshots

Provide at least one macOS screenshot in a supported size:

- 1280 × 800
- 1440 × 900
- 2560 × 1600
- 2880 × 1800

Capture Settings plus the teleprompter overlay. Screenshots are uploaded in App Store Connect; they are not embedded in the binary.

---

## Step 4 — Archive and upload

### Option A — Script (after `signing.env` has `APPLE_TEAM_ID`)

```bash
./scripts/archive-for-app-store.sh
```

This:

1. Refreshes `appStore/TelePro.app` (sandbox preview).
2. Creates `appStore/TelePro.xcarchive`.
3. Exports under `appStore/export/` (typically a `.pkg` for Mac App Store Connect).

Upload the exported package with **Transporter** (Mac App Store) or **Xcode → Window → Organizer → Distribute App**.

### Option B — Xcode UI

1. Product → **Destination** → **Any Mac**.
2. Product → **Archive**.
3. Organizer → **Distribute App** → **App Store Connect** → Upload.
4. Keep automatic signing unless your org requires manual profiles.

Each new upload needs a higher **`CFBundleVersion`** (build number) in `PromptPilot/Info.plist` and `CURRENT_PROJECT_VERSION` in the Xcode target. Bump `CFBundleShortVersionString` / `MARKETING_VERSION` for each public store version (for example `1.0.0` → `1.0.1`).

Encryption: `ITSAppUsesNonExemptEncryption` is already `false` in Info.plist (standard OS crypto only), so you can skip the export compliance questionnaire on each upload.

---

## Step 5 — TestFlight

1. In App Store Connect, open TelePro → **TestFlight**.
2. Wait for processing to finish on the new build.
3. **Internal testing** — add users who are App Store Connect users on your team. No Beta App Review. Install via the TestFlight Mac app.
4. **External testing** — create a group, add testers (email or public link), submit for **Beta App Review** once. Include notes:

   > TelePro is a menu bar app (no Dock icon). On first launch, Settings opens automatically. Look for the TelePro logo in the menu bar. Create a script, then choose Show Teleprompter or press Option-Command-P. No account or network access. All scripts stay on the Mac.

5. Confirm on a clean Mac (or a second user account):
   - Settings opens on first launch.
   - Script create / import / export works.
   - Overlay shows and scrolls.
   - Global shortcuts work.
   - Automatic activation with Zoom (or another enabled app) works.
   - Launch at Login works when the app is in `/Applications`.

---

## Step 6 — App Review → release

1. Attach a build on the **App Store** version page.
2. Fill **App Review Information** (contact email/phone).
3. **Notes for Review** (paste or adapt):

   > TelePro is an LSUIElement menu-bar utility. There is no Dock icon. On first launch the Settings window opens so the app is obviously running. Scripts and settings are stored only on device under the app sandbox container. There is no account, cloud sync, or analytics. To demo: create a short script under Scripts, then use the menu bar → Show Teleprompter, or press Option-Command-P. Overlay play/pause is Option-Command-Space. Optional: enable Automatic Activation for Zoom under Applications/Profiles.

4. Choose **Manually release this version** (recommended for the first ship).
5. Submit for Review.
6. After **Approved**, click **Release This Version** when you are ready.

---

## Compliance checklist (already implemented in the project)

- [x] App Sandbox (`PromptPilot/TelePro.entitlements`)
- [x] User-selected file read/write for import/export and choosing apps
- [x] Hardened Runtime
- [x] Privacy manifest (`PromptPilot/PrivacyInfo.xcprivacy`) — tracking off, no collected data types, no Required Reason APIs
- [x] Security-scoped access around open/save panels
- [x] Settings opens on first launch (reviewer-friendly for menu-bar apps)
- [x] `ITSAppUsesNonExemptEncryption` = false
- [x] `LSApplicationCategoryType` = Productivity
- [x] Full App Icon.iconset including @2x slots + opaque 1024 marketing PNG
- [ ] Paid Developer Program enrollment (you)
- [ ] Support URL + Privacy Policy URL hosted publicly (you)
- [ ] App Store Connect record + screenshots (you)
- [ ] Distribution-signed archive upload (after Team ID)

---

## Sample privacy policy (host on any public URL)

You may publish something equivalent to the following on your site and paste that URL into App Store Connect.

> **TelePro Privacy Policy**
>
> TelePro (by FathomKey) is a local teleprompter for macOS. Scripts, profiles, and settings are stored only on your Mac inside the app’s sandbox container. TelePro does not create accounts, does not collect personal data, does not use analytics or advertising, and does not send script text or settings to any server. If you contact us for support, we use the information you send only to respond to that request.
>
> Contact: [your support email]
>
> Effective date: 2026-03-02

---

## Troubleshooting

| Symptom | What to check |
|---|---|
| Archive fails with signing errors | Team selected in Xcode; bundle ID registered; Apple ID session valid |
| Sandbox preview cannot import a file | File must be chosen via the open panel (security-scoped access is required) |
| “App appears to do nothing” in review | First-launch Settings path; Review Notes explain the menu bar |
| Scripts missing after installing store build | Expected — different data path; re-import exports from the old app |
| TestFlight build stuck “Processing” | Wait up to ~30 minutes; check email for binary rejection reasons |
| Bundle ID unavailable | Change to a unique ID you own in Info.plist + Xcode target |

---

## Versioning reminder

| Field | When to bump |
|---|---|
| `CFBundleVersion` / `CURRENT_PROJECT_VERSION` | Every upload to App Store Connect |
| `CFBundleShortVersionString` / `MARKETING_VERSION` | Every new store-facing release |

Current starting values: marketing **1.0.0**, build **1**.
