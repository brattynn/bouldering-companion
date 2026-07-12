# Bouldering Companion

A local-first Flutter app for tracking bouldering gym visits, route progress, gear purchases, and family membership QR codes — mobile-first, with a full adaptive desktop layout for sitting down and logging data in detail.

Built solo end-to-end: product scoping, data modeling, and implementation, with an automated test suite covering every major user flow.

|                             |                          |
| --------------------------- | ------------------------ |
| ![Log Visit](docs/screenshots/log_visit.png) | ![Routes](docs/screenshots/routes.png) |
| ![Visits](docs/screenshots/visits.png)       | ![Membership](docs/screenshots/membership.png) |

## Why this exists

Ad-hoc tracking of gym visits, project progress, and membership logistics (six family members, six separate QR codes, replaced monthly) doesn't scale on sticky notes. This app replaces that with something purpose-built: quick logging optimized for one-handed use mid-session, and a slower, detail-oriented desktop view for the days you actually want to sit down and review progress.

## Features

**Log Visit** — the fast path. Pick a date (defaults to today, but backfillable), see every route including ones the gym has since taken down, tap through to log sends/fails/notes per route, save the whole session in one transaction.

**Routes** — a photo-forward grid of every route at the gym, past and present. V-rating badges, an archive toggle for routes the gym has retired (bring them back if they return), and a detail view showing the full session-by-session history for that route with live aggregate stats (total sends, fails, completion rate).

**Visits** — session history grouped by month, with all-time / this-year / this-month visit counts up top. Drill into any visit to edit its date, add a route you forgot to log, or edit/delete individual entries — independent of the quick Log Visit flow.

**Membership** — six fixed QR code slots (one per family member), each holding a photo and an editable name; uploading a new code overwrites the old one and cleans up the old file. Below that, a running purchase log with an all-time total.

**Backup & Restore** — this app stores data locally only, by design (see [Local-first, on purpose](#local-first-on-purpose) below). A settings icon on every tab bundles the database and all photos into a single zip you can save anywhere, and restores from one — the only form of "sync" this app has.

## Screenshots

The screenshots above were captured against real (seeded) data using [`tool/seed_demo_data.dart`](tool/seed_demo_data.dart) — run the app once to create its database, then run that script and relaunch to populate a realistic demo dataset for yourself.

## Tech stack

| Layer | Choice | Why |
| --- | --- | --- |
| Framework | Flutter / Dart | One codebase for mobile (Android) and desktop (Windows) with genuinely adaptive layouts, not a scaled-up phone UI. |
| Local database | [Drift](https://drift.simonbinder.eu/) (SQLite) | Type-safe, compile-time-checked queries and a real migration framework, with `Stream` queries that make the UI reactive for free. |
| State management | [Riverpod](https://riverpod.dev/) | Plays cleanly with Drift's stream-based queries via `StreamProvider`; no `BuildContext` coupling. |
| Routing | [go_router](https://pub.dev/packages/go_router) | `StatefulShellRoute.indexedStack` is the right primitive for 4 persistent tabs, each with its own navigation stack. |
| Images | [image_picker](https://pub.dev/packages/image_picker) | Camera + gallery on Android, native file picker on Windows, from one API. |
| Backup | [archive](https://pub.dev/packages/archive) + [file_selector](https://pub.dev/packages/file_selector) | Pure-Dart zip encode/decode, Flutter-team-maintained save/open dialogs. |

No backend, no auth, no network calls anywhere in the app — everything lives in a SQLite file and an images folder in the platform's local app-data directory.

## Architecture

Feature-first structure: each tab is a self-contained feature with its own Riverpod providers and screens, sharing a single schema so there's one source of truth for data that spans features (a Route is referenced from the Routes tab, the Log Visit flow, and Visit detail screens alike).

```
lib/
  core/
    db/            Drift schema (tables, DAOs) — the single source of truth
    theme/          Hand-built ColorScheme (light + dark), not algorithmic seeding
    routing/        go_router config + the adaptive mobile/desktop shell
    services/       Image file storage, zip backup/restore
    widgets/        Shared UI: rating badges, confirm dialogs, the sends/fails stepper
  features/
    routes/         List, edit, detail (+ per-route history)
    log_visit/      The quick-entry flow
    visits/         Session history, grouped by month
    membership/     QR slots + purchases
    backup/         Export/import screen
```

### The data model's one interesting decision

A route's stats (total sends, fails, completion rate) are **never stored** — they're derived by aggregating `VisitRouteLogs`, one row per route touched per visit (`sends`, `fails`, `notes`). Attempts is `sends + fails`, computed, not stored. This costs an extra join at read time but means the app can show *when* a route was sent and how attempts trended across sessions — a plain running counter on the route can't answer either question, and re-deriving stats live means there's never a "total" that can drift out of sync with the actual log entries.

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) (this was built against 3.41 / Dart 3.11) with Windows desktop and/or Android support enabled.

```bash
git clone https://github.com/brattynn/bouldering-companion.git
cd bouldering-companion
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # generates lib/**/*.g.dart
flutter run -d windows   # or -d <android-device-id>
```

> **Windows-specific note:** Drift's `sqlite3` package (v3+) bundles its native binary via Dart's build-hooks system. If `flutter run`/`flutter test`/`flutter build` fails with a `PathExistsException` or `PathNotFoundException` mentioning `sqlite3.dll`, delete the stale cache and retry: `rm -rf build/native_assets .dart_tool/hooks_runner`.

### Running the tests

```bash
flutter test
```

15 tests: DB-level unit tests for the schema/migrations/aggregate queries, plus full `testWidgets` end-to-end flows (not just unit tests) for every tab — add-a-route, log-a-visit, edit-a-visit, purchases CRUD, backup screen, and a dark-mode render check across all four tabs.

## Installing on Windows (as a regular app, not a dev build)

Grab `BoulderingCompanion-Setup-<version>.exe` from the [latest release](https://github.com/brattynn/bouldering-companion/releases/latest), run it, and click through the installer — Start Menu entry, optional desktop shortcut, and a real uninstaller, no different from installing any other Windows app. It doesn't need administrator rights (it installs to your own user profile, not `Program Files`), so there's nothing to elevate.

The one bit of friction: it's unsigned (no paid code-signing certificate for a personal project), so Windows SmartScreen will show a "Windows protected your PC" prompt the first time. Click **More info → Run anyway**. That's it — same one-time step as installing most indie/open-source Windows software.

### Building the installer yourself

Requires [Inno Setup](https://jrsoftware.org/isinfo.php) (free, no certificates or elevation involved):

```bash
flutter build windows --release
iscc installer/bouldering_companion.iss
```

Output lands at `installer/output/BoulderingCompanion-Setup-<version>.exe`.

<details>
<summary>Alternative: a signed <code>.msix</code> package</summary>

The project also supports packaging as a Microsoft Store-style `.msix`, which is more "correct" for Windows but requires generating and trusting a code-signing certificate — more setup for not much practical benefit on a personal machine, which is why Inno Setup is the default above. If you want it anyway:

```powershell
# 1. Generate a signing certificate (one-time; keep the .pfx and its password out of version control)
$cert = New-SelfSignedCertificate -Type Custom -Subject "CN=brattynn" -KeyUsage DigitalSignature `
  -FriendlyName "Bouldering Companion" -CertStoreLocation "Cert:\CurrentUser\My" `
  -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.3", "2.5.29.19={text}")
$pwd = Read-Host -AsSecureString "Certificate password"
Export-PfxCertificate -Cert "cert:\CurrentUser\My\$($cert.Thumbprint)" -FilePath "windows\installer\bouldering_companion.pfx" -Password $pwd
Export-Certificate -Cert "cert:\CurrentUser\My\$($cert.Thumbprint)" -FilePath "windows\installer\bouldering_companion.cer"
```

```bash
# 2. Build the signed package
dart run msix:create --certificate-path windows/installer/bouldering_companion.pfx --certificate-password <your password>
```

```powershell
# 3. Trust the certificate, then install (needs an administrator PowerShell)
Import-Certificate -FilePath "windows\installer\bouldering_companion.cer" -CertStoreLocation Cert:\LocalMachine\TrustedPeople
Add-AppxPackage -Path "build\windows\x64\runner\Release\bouldering_companion.msix"
```

</details>

## Local-first, on purpose

Every device's data is independent — there's no account, no server, no sync. This was a deliberate scope decision, not a missing feature: manual zip export/import (the Backup & Restore screen) covers "I got a new phone" or "I want a safety copy," without the complexity, cost, or privacy surface of a real backend for what's fundamentally a single-user local logging app.

## Known limitations

- **iOS/macOS aren't supported.** This was built entirely on a Windows machine with no Mac available, so Android and Windows are the only targets. The codebase has no iOS-specific blockers — adding it back is mostly a `flutter create --platforms=ios` plus platform testing away.
- **Fonts:** the design calls for a rounded sans (functional UI) and a script/serif accent (headers only) — the typography system (`AppTypography` in `lib/core/theme/app_theme.dart`) is wired up but currently falls back to the system default font, since no specific font files have been bundled yet.
- **Palette:** the color values in `lib/core/theme/app_colors.dart` are a close approximation of a reference mood-board image, refined once for WCAG AA button-text contrast — not sampled pixel-for-pixel.

## License

MIT — see [LICENSE](LICENSE).
