# Drillvy

Drillvy is an offline-first mobile app for field crews. Crews record drilling activity, including hole IDs, activity dates, accelerometer and gyroscope readings, core photos, and work status. All records are stored locally in SQLite. Sync to a server is planned for a later release.

## Features

- **Offline tab**: Lists local draft records. Drafts can be created, autosaved, edited, deleted (with undo), or submitted.
- **Online tab**: Lists local submitted records. Submitted records open read-only.
- **Sensor capture**: Averages accelerometer and gyroscope readings over a 1-second window and flags unsteady readings.
- **Photo compression**: Compresses core photos to JPEG under 100,000 bytes and strips EXIF metadata, including GPS coordinates.
- **Autosave**: Saves draft edits 800 ms after the last change, when the Hole ID is valid.
- **Delete with undo**: Draft deletion has a 4-second undo window.
- **Localization**: English (`en`) and Indonesian (`id`) through `flutter_localizations` and ARB files.
- **Themes**: Light, Dark, and System.

Validation rules:

- Hole ID: up to 50 characters, trimmed before saving. Duplicate Hole IDs show a warning but do not block saving.
- Save as Draft: requires a non-empty Hole ID.
- Submit: requires all six fields: activity date, Hole ID, accelerometer reading, gyroscope reading, compressed photo, and work status (`complete` or `not_complete`).

## Screenshots

| Home (grid) | Home (list) | Form | Detail |
| --- | --- | --- | --- |
| ![Home grid](docs/screenshots/device/dark-home-grid.png) | ![Home list](docs/screenshots/device/light-home-list.png) | ![Form](docs/screenshots/device/dark-form-middle.png) | ![Detail](docs/screenshots/device/light-detail.png) |

Tablet size (the same phone with its window set to a tablet size, two panels):

| Portrait, dark | Portrait, light | Landscape, dark |
| --- | --- | --- |
| ![Tablet portrait dark](docs/screenshots/device/dark-tablet-draft-form.png) | ![Tablet portrait light](docs/screenshots/device/light-tablet-detail.png) | ![Tablet landscape dark](docs/screenshots/device/dark-tabletland-draft-form.png) |

More images (dark, light, landscape, tablet, golden renders) are on the Screenshots page of the docs site.

## Requirements

- Flutter 3.44.6 (stable channel)
- Dart 3.12.2 (SDK constraint `>=3.12.2 <4.0.0`)

Package versions are pinned in `pubspec.yaml`.

## Setup and run

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # drift code
flutter gen-l10n                                           # translations
flutter run --profile -d DEVICE_ID                         # no flavors, no env files
```

Replace `DEVICE_ID` with the ID from `flutter devices`. Sensors need a real phone.

In debug and profile builds, Settings shows **Fill sample data** and **Remove all sample data**. They add sample drafts and submitted records with bundled core photos. A release build hides them (`AppInfo.showSampleData` is `!kReleaseMode`).

Release builds:

```bash
flutter build apk --release
flutter build ios
```

## Tests

| What | Command |
| --- | --- |
| Static analysis | `flutter analyze --fatal-infos` |
| Unit, widget, golden and screen size tests | `flutter test` |
| Update golden images | `bash tool/update_goldens.sh` |
| Integration flow (device) | `flutter test integration_test/app_flow_test.dart -d DEVICE_ID` |
| Scroll performance (device, profile) | `flutter drive --profile -d DEVICE_ID --driver=test_driver/perf_driver.dart --target=integration_test/perf_scroll_test.dart` |
| Everything (codegen, analyze, tests, coverage, secret scan) | `bash tool/verify.sh` |

`flutter drive` reinstalls the app and clears its data on the phone.

**Coverage:** line coverage of `lib/` is 95.29% (4992 of 5239 lines, measured 2026-12-09, generated code and `main.dart` excluded). The gate `dart run tool/check_coverage.dart coverage/lcov.info` asks for no uncovered line, so it does not pass yet. See the Test reference page for the folder table.

The suite has 1121 tests, including 72 golden images (phone, small phone, tablet portrait and landscape, phone landscape, light and dark) and a screen size matrix.

## Tech stack

| Package | What it does | Why Drillvy needs it |
| --- | --- | --- |
| Flutter 3.44.6 | UI for Android and iOS | One code base, same look on every phone |
| flutter_bloc (Cubit) | State holders | Rules stay out of widgets and are easy to test |
| get_it | Service locator `sl<Type>()` | One place wires services; tests swap in fakes |
| go_router | Routes and deep links | Reopen a form from a recovered photo; links for later features |
| drift + sqlite3 | Type-safe local SQLite | Offline storage, reactive lists, CHECK constraints, migrations |
| sensors_plus | Accelerometer and gyroscope | The core capture feature |
| image_picker, flutter_image_compress, permission_handler | Camera, gallery, JPEG under 100,000 bytes, camera permission | Core photo without GPS data, recovered if Android kills the app |
| shared_preferences | Key-value storage | Theme, language, grid choice |
| uuid | UUID v4 | Stable key per activity for a future sync |
| intl, flutter_localizations | Translations and dates | English and Indonesian |
| mocktail, bloc_test, fake_async | Test tools | Fakes, state order checks, fake clock |

The full list (every package, version, reason and rejected alternative) is on the Tech stack page of the docs site.

## Project structure

The code follows a feature-first MVVM architecture. Pages and widgets read state from Cubits. Cubits call repositories and services. Services and the repository are registered in get_it (`sl`). There is no separate use-case layer.

```text
lib/
├── main.dart                  Starts the app
├── injection_container.dart   get_it setup: sl<Type>()
├── app/            App shell: DrillingApp, buildApp, nav bar, router
├── core/
│   ├── config/     App info and performance switches
│   ├── constants/  App limits (AppLimits)
│   ├── database/   Drift database (AppDatabase)
│   ├── layout/     Phone and tablet size classes
│   ├── resources/  Failure and data state types
│   ├── services/   Image, sensor, settings, and error log services
│   ├── theme/      Colors, theme, and design tokens
│   ├── utils/      Date formatting
│   └── widgets/    Shared UI parts
├── features/
│   ├── drilling/   Models, repository, Cubits, pages, widgets
│   └── settings/   Settings page, sample data seeder, Cubits
└── l10n/           ARB files (app_en.arb, app_id.arb) and generated code
test/               Unit, widget, golden, screen size matrix
integration_test/   Device flow and performance tests
docs/               ADRs, runbook, design briefs
docs-site/          Documentation website (Astro Starlight)
```

Every folder and file is explained on the Project structure page of the docs site.

## Documentation

The documentation website lives in `docs-site/`:

```bash
cd docs-site
npm install
npm run build        # also regenerates the file reference, test reference, coverage and screenshots pages
npm run dev          # local preview
npm run security:scan
```

Pages (English, with an Indonesian mirror under `/id/`): Get started, Tech stack, Product requirements (PRD), User flows, Data model (ERD), Startup flow, Guides, Features, Concepts, Reference, Contributing, Project structure, Architecture, Testing, Test reference (with coverage), Performance, Runbook, Decisions, Screenshots.

Also in the repo:

- Architecture decision records: [docs/adr](docs/adr). Start with [ADR-001](docs/adr/ADR-001-mvvm-without-use-cases.md). [ADR-017](docs/adr/ADR-017-single-build-no-flavors.md) removed flavors and [ADR-018](docs/adr/ADR-018-get-it-service-locator.md) added get_it.
- Runbooks: [docs/runbook](docs/runbook).
