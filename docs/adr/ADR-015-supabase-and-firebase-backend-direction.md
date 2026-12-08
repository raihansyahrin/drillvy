# ADR-015: Supabase and Firebase Backend Direction

- **Status:** Proposed
- **Date:** 2026-12-08

## Context

The Online tab currently means locally submitted data, not a server response. The MVP has no account or network call. Later synchronization and AI assistance need an explicit backend boundary.

## Decision

Explore Supabase for activity data, Auth, Storage, row-level access control, and server-side functions; explore Firebase for crash reporting, analytics, messaging, and remote configuration. Keep credentials and any future AI provider key on a trusted backend. Define ownership, offline conflict resolution, consent, migration, and access rules before connecting either service. Existing UUIDs provide a possible idempotency key for sync, but do not establish a sync protocol by themselves. This ADR supplies direction only: no SQL, provider setup, package, or app network behavior is part of the MVP.

## Consequences

### Positive

- Future work has a candidate division between application data and operational services.

### Negative

- Two vendors add cost and operational complexity if adopted.
- Security rules and offline conflict behavior remain open decisions.

## Alternatives considered

- Direct client-to-AI calls: rejected because provider secrets cannot be kept in a mobile app.
- Implement sync in the MVP: rejected because local data correctness comes first.

## Sources

- [Current repository](../../lib/features/drilling/data/repositories/drilling_repository.dart)
- [Supabase documentation](https://supabase.com/docs)
- [Firebase documentation](https://firebase.google.com/docs)
