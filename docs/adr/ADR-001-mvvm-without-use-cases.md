# ADR-001: MVVM Without Use Cases

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

The application is an offline-first field data logger with a focused domain: listing local drafts and submitted records, editing and validating a drilling activity form, capturing sensor averages and compressed photos, and persisting user preferences. Adding Clean Architecture `UseCase` classes for every single repository or service call in a small-to-medium feature set introduces boilerplate, indirection, and extra mock wiring without meaningful domain isolation benefits.

## Decision

Adopt a feature-first MVVM structure (`Pages/Widgets -> Cubits -> Repositories/Services -> Drift SQLite & Platform Adapters`) without an intermediate use-case layer.

- **Views (`ui/pages/`, `ui/widgets/`)** render state and forward user intents to Cubits.
- **ViewModels (`ui/cubit/`)** coordinate validation (`ActivityValidatorHelper`), `DrillingRepository`, `SensorService`, `ImageService`, and `SettingsService`.
- **Models (`data/models/`, `data/repositories/`, `core/services/`)** encapsulate SQLite persistence, typed `DataState<T>` / `AppFailure` results, and platform plugin adapters.

## Consequences

### Positive

- Lower boilerplate and faster onboarding for contributors navigating `lib/features/`.
- Direct, traceable call paths from UI actions to `DrillingRepository` and core services.
- Simpler unit testing of Cubits using `bloc_test` and `mocktail` without trivial pass-through use-case mocks.

### Negative

- If a future feature requires complex multi-repository orchestration shared across several Cubits, a dedicated coordinator or use-case class may need to be introduced selectively at that time.

## Alternatives considered

- **Clean Architecture with Use Cases**: Rejected for the MVP because most operations are single-repository or single-service calls; wrapping each method in a `UseCase` class adds unnecessary indirection.
- **Riverpod (`riverpod` / `flutter_riverpod`)**: Rejected in favor of `flutter_bloc: 9.1.1` and `equatable: 3.0.0`, which provide explicit Cubit state classes, `RepositoryProvider` dependency injection, and straightforward `bloc_test: 10.0.0` verification.
- **Plain `provider` with `ChangeNotifier`**: Rejected because mutable `ChangeNotifier` state is harder to snapshot and diff cleanly than immutable `Equatable` Cubit states.

## Sources

- [Flutter App Architecture Guide](https://docs.flutter.dev/app-architecture/guide)
- [BLoC Library Documentation](https://bloclibrary.dev/)
- [flutter_bloc on pub.dev](https://pub.dev/packages/flutter_bloc)
