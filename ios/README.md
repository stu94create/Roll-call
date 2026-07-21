# Roll Call

A native iOS attendance / register app. Create groups (classes, teams, clubs,
cohorts), add members, mark who's present, and keep a full attendance history —
with first-class VoiceOver support.

This is a fresh, standalone SwiftUI rewrite of the original Roll-Call web app. It
does **not** modify the original PWA; that repo is used only as a feature
reference.

## What it does

- **Groups** — name, organisation, icon, colour, email recipients, reusable
  subject titles. Quick-start templates (Class / Team / Club / Coaching).
- **Members** — add one at a time or paste a whole list; search, rename, delete.
- **Take a register** — mark each member present / absent / late / excused,
  "mark all", then save. Each saved register is a dated **session**.
- **History** — per-group and per-member attendance rates and a "missed the
  last 3 sessions" flag, all derived from saved sessions.
- **Export** — one-tap email of a register, plus CSV / share sheet.
- **iCloud sync (optional)** — syncs across *your own* devices via your private
  iCloud (SwiftData + CloudKit). No accounts, no server, no cross-person sharing.
- **Backup** — export/restore everything as a JSON file.

## Accessibility (native advantages over the web version)

- **Custom VoiceOver actions** — swipe up/down on a member to mark, rename, or
  delete, with no visual gestures required.
- **Custom rotors** — spin the rotor to jump to "Not yet marked" or "Absent"
  members while taking a register.
- **Magic Tap** saves the register; mark/save changes are **spoken**.
- Full Dynamic Type, adjustable text size, and adaptive colour themes.

## Tech

- SwiftUI, iOS 17+.
- SwiftData for persistence, optionally backed by the user's private CloudKit
  database (toggle in Settings).
- No backend, no third-party dependencies.

## Building without a Mac

The Xcode project is generated from `project.yml` by
[XcodeGen](https://github.com/yonaskolb/XcodeGen), and builds run on
[Codemagic](https://codemagic.io) cloud macOS machines — so no local Mac or
Xcode is needed.

- **`ios-simulator-build`** (in `codemagic.yaml`) runs on every push with no
  setup and proves the app compiles.
- **`ios-testflight`** builds a signed app and uploads it to TestFlight so you
  can install it on your iPhone. It needs a one-time setup (Apple Developer
  Program, an App Store Connect API key in Codemagic, and the CloudKit container
  enabled). See the comments in `codemagic.yaml`.

Loop: **edit Swift → push → Codemagic builds + signs → TestFlight → open on your
iPhone.**

## Project layout

```
project.yml                 XcodeGen spec (generates RollCall.xcodeproj)
codemagic.yaml              cloud build workflows
Sources/RollCall/
  RollCallApp.swift         @main + text-size preference
  RootView.swift            bottom tab bar (Groups / History / Settings)
  Persistence.swift         ModelContainer (local or CloudKit)
  Models/                   Group, Member, Session, AttendanceMark + stats
  Groups/                   group list, editor, detail, presets
  Members/                  member management (single / paste / search)
  Attendance/               take register (rotors, custom actions, Magic Tap)
  History/                  per-group / per-member history, session detail
  Export/                   email, CSV, share sheet
  Settings/                 iCloud toggle, backup/restore, help
  DesignSystem/             themes, VoiceOver announcer
```

## Configuration

Bundle id and CloudKit container are set in `project.yml` and
`Sources/RollCall/RollCall.entitlements` (default `com.stu94create.rollcall` /
`iCloud.com.stu94create.rollcall`). Change both together if you use a different
identifier.
