# Production bug runbook

This runbook covers a future distributed release. The current MVP stores records only on each device. The Online tab contains local submitted records. There is no server-side copy to restore from, so protect app storage during diagnosis. Staging error-log UI, Crashlytics, Remote Config, and release tags are planned capabilities; check they exist before using those steps.

## Severity and response targets

| Level | Example | Initial response target |
| --- | --- | --- |
| S1 | Reproducible data loss, corrupt records, widespread startup crash | 1 hour; pause rollout immediately |
| S2 | Save or Submit fails for a material group of users | 4 hours; decide rollout pause |
| S3 | Recoverable feature defect with a workaround | 1 business day |
| S4 | Cosmetic issue without lost work | 3 business days |

Targets start when the team receives a report. Record owner, time, affected version, and next update time. Escalate severity if new evidence shows loss of local data.

## Triage without exposing field data

1. Record device model, OS version, app version/build number, environment, exact action, and whether the issue reproduces offline. Ask for the time and error message, not Hole ID or photo.
2. Preserve app storage. Do not uninstall, clear data, or overwrite the only affected device. If a backup can be made safely, keep it access-controlled.
3. On a staging build with Settings > Log error, collect only the needed redacted log lines. On the current checkout, that screen is absent. After ADR-013 is implemented, correlate Crashlytics reports with version and device, allowing for delayed offline upload.
4. Reproduce on an isolated device or test database. Add a regression test that fails for the reported cause before changing code. Include save interruption, duplicate taps, permission denial, and old-schema migration as relevant.

## Fix and release

1. Start `hotfix/<id>` from the affected release tag when one exists. If no tag exists, record the exact shipped commit and branch from it. Change the root cause, keep existing tests, and review data migration and privacy effects.
2. Run [`tool/verify.sh`](../../tool/verify.sh) with enough disk space. Build and test staging on a device when the staging flavor exists; until then, use the available build configuration. Verify the original reproduction and a neighboring normal path.
3. For an Android Play app update, use a staged rollout of 5%, then 20%, then 100%, checking crash, save, and data-loss signals at each step. A first production release cannot use a staged rollout. Pause or halt an update on regression. Follow the equivalent controlled release process for iOS when distribution is available.
4. If rollback is necessary, ship the previous known-good code as a new version with `versionCode` increased by at least one; store-installed Android apps cannot downgrade in place. Test that the older code can read the current local schema before release. If it cannot, make a compatible forward fix instead. A Remote Config force-update dialog becomes an option only after ADR-013 is implemented and must have an offline fallback.
5. Write a short incident note under `docs/incidents/` after recovery: timeline, impact, root cause, verification, release versions, and prevention. Redact device data and user content.

## Sources

- [Verification script](../../tool/verify.sh)
- [Play Console release guidance](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en)
- [ADR-013](../adr/ADR-013-observability-roadmap.md)
