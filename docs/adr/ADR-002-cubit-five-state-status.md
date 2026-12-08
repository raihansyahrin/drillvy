# ADR-002: Cubit with Five-State Status

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

Screens and asynchronous workflows in the app (such as loading an activity form or seeding sample data) need predictable UI states for initial setup, loading indicators, populated content, empty results, and error recovery. Ad-hoc boolean flags (`isLoading`, `hasError`, `isEmpty`) easily drift into impossible combinations (for example, `isLoading == true` and `hasError == true` simultaneously).

## Decision

Standardize Cubit state classes on a five-value status enum (`initial`, `loading`, `loaded`, `empty`, `error`) paired with convenience boolean getters (`isInitial`, `isLoading`, `isLoaded`, `isEmpty`, `isError`) and an immutable `Equatable` state object.

For example:
- `ActivityFormStatus { initial, loading, loaded, empty, error }` in `ActivityFormState`
- `SampleDataStatus { initial, loading, loaded, empty, error }` in `SampleDataState`

Long-lived form sub-operations that run concurrently with `loaded` content (such as `isSaving`, `pickingPhoto`, and `capturing` sensors) are tracked as dedicated fields on `ActivityFormState` rather than replacing the primary `status`.

## Consequences

### Positive

- Eliminates contradictory loading/error/empty flag combinations at compile time.
- Makes widget rendering exhaustive and consistent across features via `switch (state.status)`.
- Works cleanly with `bloc_test` and `Equatable` value equality.

### Negative

- Requires each new async Cubit to define its status enum and helper extension, slightly increasing initial state-file lines compared to raw booleans.

## Alternatives considered

- **Separate subclasses per state (`Initial`, `Loading`, `Loaded`, `Error`)**: Rejected for form-heavy screens because switching state subclasses discards retained form draft data (`draft`, `lastSavedAt`, `duplicateNotice`) during reloads or transient errors unless duplicated across every subclass.
- **Boolean flags (`isLoading`, `isError`, `isEmpty`)**: Rejected due to invalid state combinations and scattered conditional checks in widgets.
- **Full `Bloc` with event classes (`flutter_bloc: 9.1.1`)**: Rejected in favor of `Cubit` because UI intents map 1:1 to methods without needing complex event-stream transformations (`debounceTime` is handled directly inside `ActivityFormCubit`).

## Sources

- [BLoC Concepts: Cubit](https://bloclibrary.dev/bloc-concepts/#cubit)
- [equatable on pub.dev](https://pub.dev/packages/equatable)
