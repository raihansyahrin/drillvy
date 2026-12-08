# ADR-000: Record Architecture Decisions

- **Status:** Accepted
- **Date:** 2026-12-08

## Context

The offline field app has decisions about local data, sensors, photos, and future services that need a durable explanation beyond code comments.

## Decision

Keep one numbered Markdown file per decision in `docs/adr/`. Each file records Status, Date, Context, Decision, Consequences (positive and negative), Alternatives considered, and Sources. `Accepted` describes the implementation choice; `Proposed` describes future work and is not a claim that it exists. Keep an accepted decision accurate when code changes, or add a new ADR that supersedes it. Use relative links for repository evidence and direct links for external sources.

## Consequences

### Positive

- A reviewer can trace a choice to its reason and to code.

### Negative

- A changed implementation needs a matching document update.

## Alternatives considered

- Comments only: rejected because they do not preserve alternatives and trade-offs.
- One long architecture document: rejected because separate decisions are easier to update.

## Sources

- [Existing ADR index](./ADR-001-mvvm-without-use-cases.md)
- [Architecture Decision Records](https://adr.github.io/)
