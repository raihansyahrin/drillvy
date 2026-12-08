# ADR-005: Draft-to-Submitted Lifecycle

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

Field crews often start logging a drilling activity before all measurements or core photos are ready, or they may experience interruptions mid-shift. However, once a record is finalized for submission, it must be complete and immutable so submitted field evidence cannot be silently altered before synchronization.

## Decision

Model every activity with a two-state lifecycle (`record_status` in `'draft' | 'submitted'`) enforced across both UI validation and `DrillingRepository`:

1. **Draft (`record_status = 'draft'`)**:
   - Displayed on the **Offline** tab.
   - Requires only a non-empty trimmed `holeId` (max 50 characters) via `ActivityValidatorHelper.forDraft`.
   - Supports 800 ms debounced autosave (`AppLimits.autosaveDebounce`), manual **Save as Draft**, editing, and deletion with an 8-second undo window (`AppLimits.undoDuration`).
2. **Submitted (`record_status = 'submitted'`)**:
   - Displayed on the **Online** tab.
   - Transition requires all 6 fields (`activityDate`, `holeId`, `accelerometer`, `gyroscope`, `photoPath`, `workStatus`) via `ActivityValidatorHelper.forSubmit`.
   - Sets `submitted_at` timestamp and locks the record in read-only mode (`readOnly = true` in `ActivityFormState`).
   - `DrillingRepository._saveInTransaction` guards updates with `WHERE id = ? AND record_status = 'draft'`, returning `FailureCode.notEditable` if an update targets an already submitted record.
   - Each record carries a `uuid` (`uuid: 4.6.0` v4) generated on creation for idempotent future sync.

## Consequences

### Positive

- Crews never lose partial work when interrupted in the field.
- Submitted records are tamper-resistant at both the UI and repository/SQL layers.
- Concurrent double-taps on **Submit** are deduplicated in `DrillingRepository.submit` via `_pendingSubmits`.

### Negative

- Once submitted, a record cannot be edited in place; correcting a mistake in a submitted record requires creating a new activity entry (for which duplicate Hole ID warnings inform without blocking).

## Alternatives considered

- **Single mutable record state without draft/submitted separation**: Rejected because partial records could be mistaken for complete submissions, and finalized records could be modified accidentally.
- **Allowing edits to submitted records**: Rejected because it breaks auditability of `submitted_at` and complicates future conflict resolution during cloud sync.

## Sources

- [uuid on pub.dev](https://pub.dev/packages/uuid)
- [SQLite CHECK Constraints](https://www.sqlite.org/lang_createtable.html#ckconst)
