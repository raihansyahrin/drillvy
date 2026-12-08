# ADR-011: Security Now and AI Backend Later

- **Status:** Proposed
- **Date:** 2026-12-08

## Context

The MVP stores every record on the device. It has no account, no backend, and no network call. Release builds must stay small in attack surface, and the repository must never hold secrets. A later AI backend (for example photo or note analysis) will add network calls, credentials, and personal data, so its security rules need a separate decision.

## Decision

For the MVP:

1. The release `AndroidManifest.xml` declares only the camera permission. It has no INTERNET, ACCESS_FINE_LOCATION, or ACCESS_COARSE_LOCATION. `test/tool/manifest_test.dart` checks this.
2. `android:allowBackup="false"`, release minify and resource shrinking are on, and `targetSdk` is 36 or higher.
3. iOS has `PrivacyInfo.xcprivacy` (no tracking, no collected data, required-reason APIs declared), `ITSAppUsesNonExemptEncryption=false`, and a deployment target of 13.0 or higher.
4. SQL goes only through Drift (parameterized queries). The app makes no network call.
5. Secrets never enter git. `.gitignore` covers `*.jks`, `key.properties`, `.env*`, and `coverage/`. `gitleaks detect` runs in `tool/verify.sh`.
6. Photos are stored without EXIF metadata (see ADR-007).

For a later AI backend (not decided yet): calls go through the owner's own backend, never straight from the app to a model provider. The app holds no provider API key. Users opt in before any data leaves the device.

## Consequences

### Positive

- Small attack surface and no data leaves the device.
- Secret leaks are caught before commit review.

### Negative

- Any future online feature needs a new permission, a new privacy manifest entry, and a new review of this ADR.
- Release shrinking can break reflection-based code, so keep rules may be needed later.

## Alternatives considered

- Call a model provider directly from the app. Rejected because the key would ship inside the app.
- Skip secret scanning for a local-only app. Rejected because the cost is one command.

## Sources

- Android developer docs: app backup, R8 shrinking, target API level requirements.
- Apple developer docs: privacy manifest files and required reason APIs.
