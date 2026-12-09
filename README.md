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

## Requirements

- Flutter 3.44.6 (stable channel)
- Dart 3.12.2 (SDK constraint `>=3.12.2 <4.0.0`)

Package versions are pinned in `pubspec.yaml`.

## Setup and run

```bash
flutter pub get
```

Copy the environment templates. The templates contain no secrets. `tool/verify.sh` copies missing files automatically.

```bash
cp env/dev.json.example env/dev.json
cp env/staging.json.example env/staging.json
cp env/prod.json.example env/prod.json
```

Run the app:

```bash
# Dev flavor (default for plain flutter run)
flutter run

# Staging
flutter run --flavor staging --dart-define-from-file=env/staging.json

# Production
flutter run --flavor prod --dart-define-from-file=env/prod.json
```

Dart defaults to the dev environment when no environment file is given.

## Tests

Static analysis:

```bash
flutter analyze
```

Unit and widget tests:

```bash
flutter test
```

Integration tests are in `integration_test/`. Run them on a connected device or emulator:

```bash
flutter test integration_test/app_flow_test.dart -d DEVICE_ID
```

On-device scroll performance test (profile mode):

```bash
flutter drive --profile --flavor dev -d DEVICE_ID --driver=test_driver/perf_driver.dart --target=integration_test/perf_scroll_test.dart
```

Full verification (codegen, localization, analyze, tests, coverage, and secret scan):

```bash
bash tool/verify.sh
```

Replace `DEVICE_ID` with the ID from `flutter devices`.

## Project structure

The code follows a feature-first MVVM architecture. Pages and widgets read state from Cubits. Cubits call repositories and services. Repositories and services use Drift SQLite and platform adapters. There is no separate use-case layer.

```text
lib/
├── main.dart
├── injection_container.dart   get_it setup (sl)
├── app/            App shell (buildApp), nav bar, router
├── core/
│   ├── config/     Environment configuration (AppEnv)
│   ├── constants/  App limits (AppLimits)
│   ├── database/   Drift database (AppDatabase)
│   ├── layout/     Adaptive layout for phones, tablets, and foldables
│   ├── resources/  Failure and data state types
│   ├── services/   Image, sensor, settings, and error log services
│   └── theme/      Colors, theme, and design tokens
├── features/
│   ├── drilling/   Activity models, repository, Cubits, pages, widgets
│   └── settings/   Settings page, sample data seeder, Cubits
└── l10n/           ARB files (app_en.arb, app_id.arb) and generated code
```

## Environments

Drillvy has three environments: `dev`, `staging`, and `prod`. Each has its own Android flavor and iOS scheme. The environment files are described in [ADR-014](docs/adr/ADR-014-environments-and-flavors.md).

| Environment | Sample data button in Settings | Environment banner |
|-------------|--------------------------------|--------------------|
| dev         | Shown                          | Shown              |
| staging     | Not shown                      | Shown              |
| prod        | Not shown                      | Not shown          |

In dev, the Settings page shows **Fill sample data**. It adds sample draft and submitted records with bundled sample core photos. This is useful on emulators that have no live sensors.

Local error logs are stored in the app documents directory. Dev and staging can show them from Settings.

Do not put credentials in `env/*.json`. Commit only the `.json.example` templates.

## Documentation

- Architecture decision records: [docs/adr](docs/adr). Start with [ADR-001](docs/adr/ADR-001-mvvm-without-use-cases.md).
- Runbooks: [docs/runbook](docs/runbook).
- Documentation website: will live in `docs-site/` once it is built.
