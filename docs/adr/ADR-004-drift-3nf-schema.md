# ADR-004: Drift and 3NF Schema

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

Drilling activities require reliable local persistence with reactive UI updates for the Offline and Online tabs, strict relational integrity between an activity and its sensor readings, and deterministic schema migrations. Each activity has at most one accelerometer reading and one gyroscope reading, and deleting a draft must clean up its associated sensor rows atomically.

## Decision

Use `drift` (`2.34.0`) with `drift_flutter` (`0.3.1`), `sqlite3` (`3.5.2`), and `drift_dev` (`2.34.0`) over a normalized Third Normal Form (3NF) SQLite schema in `AppDatabase`:

1. **`drilling_activities` table**: Stores `id` (auto-increment PK), `uuid` (unique text key for idempotent future sync), `hole_id`, `activity_date`, `work_status`, `record_status`, `photo_path`, `created_at`, `updated_at`, and `submitted_at`. Enforces SQL `CHECK` constraints for non-empty trimmed `hole_id`, `work_status IN ('complete', 'not_complete')`, and `record_status IN ('draft', 'submitted')`.
2. **`sensor_readings` table**: Stores `id` (PK), `activity_id` (foreign key referencing `drilling_activities.id` with `ON DELETE CASCADE`), `sensor` (`CHECK (sensor IN ('accelerometer', 'gyroscope'))`), `x`, `y`, `z`, `std_dev`, and `captured_at`, with a unique composite key on `(activity_id, sensor)`.
3. **Database pragmas**: `PRAGMA foreign_keys = ON`, `PRAGMA journal_mode = WAL`, and `PRAGMA synchronous = FULL` enabled in `MigrationStrategy.beforeOpen`.
4. **Indexes**: `idx_activity_status_updated` on `(record_status, updated_at DESC)` for tab queries and `idx_activity_hole_date` on `(lower(hole_id), activity_date)` for case-insensitive duplicate checks.

## Consequences

### Positive

- Reactive `.watch()` streams automatically update the Offline and Online tabs whenever rows change inside transactions.
- Foreign key cascade (`ON DELETE CASCADE`) guarantees no orphaned sensor readings remain when a draft is deleted.
- `CHECK` constraints and composite unique keys enforce invariants at the database engine level, not only in Dart code.

### Negative

- Requires running `dart run build_runner build` (`build_runner: 2.15.1`) after schema changes to regenerate `app_database.g.dart`.
- `drift` (`2.34.0`) and `drift_dev` (`2.34.0`) must stay version-aligned with `sqlite3` (`3.5.2`) for schema verification tooling.

## Alternatives considered

- **`sqflite`**: Rejected because it requires manual `Map<String, Object?>` serialization, lacks built-in reactive `.watch()` streams, and offers weaker compile-time query safety.
- **Denormalized single table (embedding 10+ sensor columns in `drilling_activities`)**: Rejected because sensor readings are optional during drafting and share identical structure (`x`, `y`, `z`, `std_dev`, `captured_at`); a 3NF child table avoids sparse nullable columns and scales cleanly.
- **NoSQL local stores (`Hive` / `Isar`)**: Rejected because relational foreign keys, `CHECK` constraints, and SQL indexes are needed for data integrity and future SQL-backed sync.

## Sources

- [Drift Documentation](https://drift.simonbinder.eu/)
- [drift on pub.dev](https://pub.dev/packages/drift)
- [sqlite3 on pub.dev](https://pub.dev/packages/sqlite3)
