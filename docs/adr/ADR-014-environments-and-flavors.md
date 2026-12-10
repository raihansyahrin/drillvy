# ADR-014: Dev, Staging, and Production Environments

- **Status:** Superseded by ADR-017
- **Date:** 2026-12-08

## Context

The app needs separate development, staging, and production installs for safe diagnosis without mixing test and production data.

## Decision

Use non-secret `env/dev.json`, `env/staging.json`, and `env/prod.json` with `--dart-define-from-file`; commit only `.json.example` templates. Configure Android `dev` (`.dev`), `staging` (`.stg`), and `prod` (no suffix) flavors and matching iOS schemes (`dev`, `staging`, `prod`). Set `default-flavor: dev` in `pubspec.yaml` so plain `flutter run` resolves to dev. Display an environment banner only in dev and staging. Name installed apps Drillvy DEV, Drillvy STG, and Drillvy. Verified on physical Android (`SM_A507FN`, Android 11) with `prod` and `dev` installed side by side, and on physical iPhone XS (`qwerty`, iOS 18.7.10) with the `dev` scheme. Do not place credentials in these files.

## Consequences

### Positive

- Test installs coexist with production and show their environment clearly.

### Negative

- Flavor and signing matrices add release maintenance, especially on iOS.

## Alternatives considered

- One package ID with a runtime switch: rejected because staging could overwrite production data.
- Store secrets in dart defines: rejected because client builds expose embedded values.

## Sources

- [Current Android Gradle configuration](../../android/app/build.gradle.kts)
- [Current pubspec](../../pubspec.yaml)
- [Flutter flavors guide](https://docs.flutter.dev/deployment/flavors)
