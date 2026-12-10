# ADR-018: get_it Service Locator

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

`bootstrap.dart` built the services and passed them down with `RepositoryProvider`. It needed a second file (`platform_adapters.dart`) and every test wrapped widgets in `MultiRepositoryProvider`.

## Decision

Use get_it 9.3.0. `lib/injection_container.dart` holds `sl = GetIt.instance` and `initializeDependencies()`. It registers the database, services, repository, seeder and `SettingsCubit` as singletons, and the other cubits as factories. `main.dart` calls it, then `buildApp()` in `lib/app/app.dart` loads settings, recovers a lost photo and returns the cubit providers. Widgets read services with `sl<Type>()`. Cubits stay in the tree with `BlocProvider`.
`initializeDependencies` takes optional fakes so tests can replace single services.

## Consequences

- `bootstrap.dart` and `platform_adapters.dart` are gone.
- Tests use `test/support/deps.dart`: `DepsScope` registers fakes in `sl`, `bootstrap()` builds the whole app with fakes. `flutter_test_config.dart` resets `sl` before every test.
- A missing registration fails at run time, not at compile time. Tests cover the app start.
