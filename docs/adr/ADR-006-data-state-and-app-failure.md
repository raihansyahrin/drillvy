# ADR-006: DataState and AppFailure

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

Database, sensor, and image operations can fail while the UI must retain the current draft and show a useful error.

## Decision

Return sealed `DataState<T>` values: `DataSuccess<T>` or `DataFailed<T>`. A failure carries an `AppFailure` with a `FailureCode` such as `database`, `sensorUnavailable`, `photoTooLarge`, or `notEditable`. Translate these codes to localized messages at the UI boundary. Keep causes available for diagnosis without displaying raw exceptions as user text. This is a result type for expected operational failures, not a promise that every programming error is caught.

## Consequences

### Positive

- Callers must handle success and failure explicitly.
- UI copy stays separate from repository and service code.

### Negative

- Each operation needs a small amount of result handling.

## Alternatives considered

- Throwing exceptions for every expected failure: rejected because callers would need repeated `try`/`catch` branches.
- Returning `null`: rejected because it loses the reason for failure.

## Sources

- [data_state.dart](../../lib/core/resources/data_state.dart)
- [app_failure.dart](../../lib/core/resources/app_failure.dart)
