# ADR-012: Future Platform Features

- **Status:** Proposed
- **Date:** 2026-12-08

## Context

The MVP records activities locally. Push notifications, home widgets, live activities, sharing, and CSV workflows have been requested as later possibilities, not current features.

## Decision

Keep these as separate future changes. Use existing [`go_router`](../../lib/app/router.dart) routes as the starting point for notification, widget, or live-activity deep links, and add route validation before opening records from external input. A future Share action would send a submitted record's chosen text and photo through the platform share sheet, subject to privacy review and user action. CSV export needs a deliberate scope and safe file destination. Bulk import of drill-plan Hole IDs needs input validation, UUID-based deduplication, and a Drift migration for a `planned_holes` table. None of these features is implemented or authorized to add a package in this ADR.

## Consequences

### Positive

- The MVP remains small while naming the data and routing seams for later work.

### Negative

- Each platform feature still needs permission, privacy, migration, and device testing decisions before implementation.

## Alternatives considered

- Add every platform integration now: rejected because it increases MVP scope and untested permission paths.
- Embed a share package now: rejected because a proposed feature does not justify a dependency.

## Sources

- [router.dart](../../lib/app/router.dart)
- [drilling_activity_model.dart](../../lib/features/drilling/data/models/drilling_activity_model.dart)
- [go_router documentation](https://pub.dev/packages/go_router)
