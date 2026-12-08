# ADR-013: Observability Roadmap

- **Status:** Proposed
- **Date:** 2026-12-08

## Context

The app currently has no network sink for errors, usage events, or release policy. The Wave O local error log is separate work. Production diagnosis later needs explicit privacy and connectivity rules.

## Decision

Consider Firebase Crashlytics for queued crash reports, Analytics for carefully selected non-sensitive events, and Remote Config for a minimum supported version that can drive an update dialog. A future release may replace the local error-log sink with Crashlytics only after offline behavior, consent, data retention, and failure during upload are specified. Never log Hole ID, photo bytes or paths, or sensor readings. Do not treat remote version policy as a way to recover a broken offline release; local data must remain readable. No Firebase package or service is connected by this decision.

## Consequences

### Positive

- Future observability has a clear privacy boundary and rollout purpose.

### Negative

- Reports can arrive late after offline use, and remote policy cannot fix devices that stay offline.
- Firebase adds network and disclosure obligations when implemented.

## Alternatives considered

- Upload every exception immediately: rejected because field use is offline and data may be sensitive.
- Keep only manual local logs forever: possible for MVP, but limited for distributed releases.

## Sources

- [Current bootstrap](../../lib/app/bootstrap.dart)
- [Firebase Crashlytics documentation](https://firebase.google.com/docs/crashlytics)
- [Firebase Remote Config documentation](https://firebase.google.com/docs/remote-config)
