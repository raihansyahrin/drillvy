# ADR-016: Use go_router instead of the plain Navigator

- **Status:** Accepted
- **Date:** 2026-12-10 (written after the fact; the router was already in use)

## Context

The app has few screens: Home (Offline and Online tabs), the activity form and read-only detail, and Settings. A plain `Navigator` with `MaterialPageRoute` is enough for that alone. Four concrete needs go beyond it:

1. **Process death during photo capture.** Android can kill the app while the camera is open. On restart `bootstrap.dart` reads the pending photo target and starts the router at `/activity/new` or `/activity/<id>` (`initialLocation`), so the user lands back in the form with the recovered photo.
2. **Tablet master-detail.** On tablets `router.dart` wraps Home, the form and the detail in one `ShellRoute` that shows the list pane and the detail pane together (`ActivityWorkspacePage`). The same routes render as full screens on phones.
3. **Addressable locations.** `/?tab=online`, `/activity/new`, `/activity/<id>` and `/activity/<id>/edit` give tests and navigation code one place to describe where the user is.
4. **Predictable back behavior.** Phone screens use `push` so Back returns to the previous screen; the two-pane layout uses `go` so the right pane changes in place.

## Decision

Use `go_router` (pinned in `pubspec.yaml`) with one `GoRouter` created in `lib/app/router.dart`. It is published by flutter.dev. The Flutter navigation documentation says small apps without complex deep linking can use the Navigator, that apps with deep-link needs should use the Router, and that it recommends `go_router` (or another routing package) over named routes.

## Consequences

### Positive

- One declarative route table; the recovered-photo start and the tablet shell need no custom `RouterDelegate`.
- Routes are easy to test (`test/app/router_test.dart`, `router_workspace_test.dart`).

### Negative

- Another dependency to keep current (pinned 18.1.4, latest 18.2.0 on 2026-12-07).
- `go` replaces the stack while `push` adds to it. Calling the wrong one breaks Back; this already caused a bug risk on phone landscape and is guarded by `context.useTwoPane`.

## Alternatives considered

- Plain `Navigator` and `MaterialPageRoute`: works for the phone flow, but the photo recovery start and the tablet shell would need hand-written route restoration and a custom split layout; rejected for that extra code, not because it cannot work.
- `auto_route`: code generation and another dependency with no feature this app needs beyond `go_router`.
- Named routes (`MaterialApp.routes`): not recommended by the Flutter documentation for most apps.

## Sources

- [Navigation and routing (Flutter docs)](https://docs.flutter.dev/ui/navigation)
- [go_router on pub.dev](https://pub.dev/packages/go_router)
- Code: `lib/app/router.dart`, `lib/app/bootstrap.dart`, `lib/features/drilling/ui/pages/activity_workspace_page.dart`
