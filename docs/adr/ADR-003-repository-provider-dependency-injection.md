# ADR-003: Dependency Injection with RepositoryProvider

- **Status:** Superseded by ADR-018
- **Date:** 2026-12-08

## Context

Cubits need a database repository and platform services. Tests need to substitute those dependencies without global mutable singletons.

## Decision

Create `AppDatabase`, `DrillingRepository`, and services in [`bootstrap`](../../lib/app/bootstrap.dart). Supply shared dependencies through `MultiRepositoryProvider` and Cubits through `MultiBlocProvider`. Pages read the needed Cubit or service from context. `bootstrap` accepts optional database and service instances for tests. Keep lifecycle ownership at the app root.

## Consequences

### Positive

- Dependencies are visible at composition time and tests can inject substitutes.
- `flutter_bloc: 9.1.1` already includes `RepositoryProvider`; no additional package is needed.

### Negative

- A missing provider is detected at runtime when a descendant reads it.

## Alternatives considered

- `get_it` / `injectable`: rejected because a global registry and generated wiring add setup for this small graph.
- Constructing services in pages: rejected because it hides ownership and complicates tests.

## Sources

- [bootstrap.dart](../../lib/app/bootstrap.dart)
- [flutter_bloc documentation](https://pub.dev/packages/flutter_bloc)
