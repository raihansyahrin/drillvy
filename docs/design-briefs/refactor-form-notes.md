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
