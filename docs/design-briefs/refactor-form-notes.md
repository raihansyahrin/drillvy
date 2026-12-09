# Activity form refactor: notes

## Why logic ended up in the page

The form page grew over several design rounds. Each round added a rule
next to the widget it changed. No rule said "logic goes in the Cubit",
so the page kept more of it. You were right: GetX would have put this
in the controller.

## What moved

- Missing fields for submit. The page had its own copy of
  `ActivityValidatorHelper.forSubmit`. The copy is gone.
- Filled and remaining card counts. Now `state.missingFields`.
- First unfilled card (tap on "Belum: ..."). Now `state.firstMissingField`.
- First invalid card to focus after a failed save. Now `state.firstInvalidField`.
- "Ask before discard" rule. Now `state.needsDiscardConfirm`.
- "Has a hole ID" check for the discard dialog. Now `state.hasHoleId`.

All of these are getters on `ActivityFormState`. Behavior did not change.

## What stays in the page, and why

- Scroll position, header fade, scroll-down arrow: needs the scroll
  controller and render boxes.
- Focus and `_jumpToField`: needs `FocusNode` and `BuildContext`.
- Camera permission and photo picking: navigation to permission pages.
- Haptics, screen-reader announcements, snackbars: need `BuildContext`.
- Localized field names and the saved-time text: need `AppLocalizations`.
- Navigation (`context.go`) after save or delete.

## Candidates for a later step

- `_pendingSubmit` decides which save to repeat after the duplicate
  dialog. Moving it changes timing in edge cases, so it needs a test first.
- `_setPendingPhotoTarget` writes to `SettingsService` from the page.
  Moving it changes the Cubit constructor and tests.

## Result

Before: `activity_form_page.dart` was 1588 lines, with one 780-line `build`.
After: the page is 444 lines. No method is over 80 lines and no file is over 300 lines.

Where things moved:

- Page (`pages/activity_form_page.dart`): lifecycle, cubit wiring, close,
  discard, save, duplicate and state-change handlers. The build only wires
  the scaffold, status switch and popup scope.
- Scroll state (`pages/form_scroll_controller.dart`): header show/hide,
  bottom fade, submit measurement, scroll-to-bottom, reveal of a field.
  The page owns one instance. It needs no `State` object.
- App bar (`widgets/form/form_app_bar.dart`): close/back, title, edit,
  delete and info buttons.
- Body (`widgets/form/form_body.dart`): scroll view, wide/narrow layout and
  read-only detail switch.
- Field cards: `form_identity_fields.dart` (date, hole ID, duplicate notice),
  `form_sensor_field.dart` (accelerometer and gyroscope, one widget),
  `form_photo_status_fields.dart` (photo, work status).
- Bottom: `form_bottom_actions.dart` (saved time, missing line, Save/Submit).
- Photo permission flow: `form_photo_flow.dart`.
- Scroll chrome: `form_scroll_chrome.dart` (bottom fade, arrow, hit gate).
- Loading and error views: `form_status_views.dart`.
- Popup scope: `form_pop_scope.dart`.

Keyboard state is read above the `Scaffold` and passed down. The
`Scaffold` body hides the keyboard inset from its children.

Final line counts:

- `lib/features/drilling/ui/pages/activity_form_page.dart`: 444 lines
- `lib/features/drilling/ui/pages/form_scroll_controller.dart`: 173 lines
- `lib/features/drilling/ui/widgets/form/form_app_bar.dart`: 180 lines
- `lib/features/drilling/ui/widgets/form/form_body.dart`: 205 lines
- `lib/features/drilling/ui/widgets/form/form_bottom_actions.dart`: 141 lines
- `lib/features/drilling/ui/widgets/form/form_identity_fields.dart`: 102 lines
- `lib/features/drilling/ui/widgets/form/form_photo_flow.dart`: 56 lines
- `lib/features/drilling/ui/widgets/form/form_photo_status_fields.dart`: 78 lines
- `lib/features/drilling/ui/widgets/form/form_pop_scope.dart`: 37 lines
- `lib/features/drilling/ui/widgets/form/form_scroll_chrome.dart`: 179 lines
- `lib/features/drilling/ui/widgets/form/form_sensor_field.dart`: 66 lines
- `lib/features/drilling/ui/widgets/form/form_status_views.dart`: 81 lines
