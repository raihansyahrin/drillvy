# ADR-009: Localization and Theme from Day One

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

Field crews and reviewers use Indonesian or English and may use the app in different light conditions. Retrofitting copy and colors later would spread hard-coded choices across widgets.

## Decision

Store UI strings in [`app_en.arb`](../../lib/l10n/app_en.arb) and [`app_id.arb`](../../lib/l10n/app_id.arb), generate `AppLocalizations`, and use it from widgets. Supply light and dark `AppTheme` values to `MaterialApp.router`. Persist language and `ThemeMode` through `SettingsService` and `SharedPreferencesAsync`; defaults follow the system, with English fallback for unsupported languages. The first-run language selection planned for Wave O is separate from the current language settings UI.

## Consequences

### Positive

- Copy and theme choices are centralized and can be tested independently.
- Preferences survive an app restart.

### Negative

- Each new user-facing string needs translations in both ARB files.

## Alternatives considered

- Hard-coded text in widgets: rejected because language switching would be incomplete.
- `google_fonts`: rejected because a runtime font fetch conflicts with first-run offline operation; the font is bundled.

## Sources

- [app.dart](../../lib/app/app.dart)
- [settings_service.dart](../../lib/core/services/settings_service.dart)
- [Flutter internationalization guide](https://docs.flutter.dev/ui/accessibility-and-internationalization/internationalization)
