# ADR-017: Single Build Without Flavors or Environments

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

No staging backend exists. The app stores data on the device, so a separate staging install adds no test value yet.
Flavors cost build configuration on Android (`env` dimension) and iOS (Debug-dev, Release-staging, Profile-prod configurations and schemes).
The flavors also showed a visible DEV label on installed apps.
The sample data tools now use `kReleaseMode`, so they need no environment setting.

## Decision

Ship one app: application ID `com.drillvy.app`, display name `Drillvy`, no DEV or STG label.
Remove the `env/` JSON files, `APP_ENV` and other `--dart-define` settings, the environment banner, and the `default-flavor` setting.
Show the sample data buttons in every build except release (`AppInfo.showSampleData` returns `!kReleaseMode`).
Remove the error log page. `ErrorLogService` still writes errors to a local file.

## Consequences

### Positive

- One build command: `flutter build apk --release` and `flutter build ios`.
- No DEV label on the installed app.
- Fewer config files to keep in sync on Android and iOS.

### Negative

- No staging install can coexist with production on one device.
- Revisit this decision when a staging backend exists.

## Alternatives considered

- Keep flavors: rejected because no staging backend exists and flavors add build maintenance.
- Keep `--dart-define` only: rejected because one app needs no environment value.

## Sources

- [Application config](../../lib/core/config/app_info.dart)
- [Settings page](../../lib/features/settings/ui/pages/settings_page.dart)
- [Android Gradle configuration](../../android/app/build.gradle.kts)
- [iOS project](../../ios/Runner.xcodeproj/project.pbxproj)
