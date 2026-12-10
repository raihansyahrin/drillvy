# ADR-010: Testing and Coverage

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

An offline app can lose or corrupt field records. Repository transactions, validation, interrupted photo capture, and state transitions need deterministic checks.

## Decision

Keep focused unit and widget tests in [`test/`](../../test/) and end-to-end flows in [`integration_test/`](../../integration_test/). Run [`tool/verify.sh`](../../tool/verify.sh): dependency resolution, code generation, localization generation, analysis, non-golden tests with coverage, coverage check, and gitleaks. The coverage policy targets 100% of project-owned measured code; generated and plugin adapter code is outside that target. Golden and break-UI checks are Wave O work and currently excluded by `--exclude-tags golden`. Do not weaken existing tests to satisfy the metric. Status 2026-12-10: measured coverage is 100% (5222 of 5222 lines) and the gate passes. Spots that cannot run by design (the drift table DSL and one dead painter branch behind a const flag) carry a `coverage:ignore` comment. The folder table is on the Test reference page of the docs site.

## Consequences

### Positive

- The same local command checks static analysis, behavior, measured coverage, and committed secrets.
- Fast tests cover failures without requiring a device for every iteration.

### Negative

- Full verification regenerates files and downloads dependencies; it needs disk space.
- Coverage does not replace device testing or visual checks.

## Alternatives considered

- Coverage as the only quality gate: rejected because it does not prove behavior.
- Device-only testing: rejected because failure paths are difficult to reproduce reliably.

## Sources

- [verify.sh](../../tool/verify.sh)
- [check_coverage.dart](../../tool/check_coverage.dart)
- [Flutter testing guide](https://docs.flutter.dev/testing/overview)
