# Architecture

## Purpose
Decide where financial logic lives, how components are bounded, and what consistency model the system relies on — without imposing a new architecture on an existing project.

## Principles
- **Adapt, do not impose.** Match the project's existing layering, naming and boundaries. Introducing a competing pattern is a defect.
- **One owner per financial fact.** Exactly one service owns wallet balances; exactly one owns the ledger. Shared write access to money is how drift starts.
- **Money logic belongs in the domain layer**, not in controllers, not in ORM hooks, not in the UI.
- **Consistency model is a decision, not an accident.** Say whether a flow is strongly consistent, eventually consistent with a reconciler, or explicitly compensating.
- **Boundaries follow failure domains.** If two things must be atomic, do not put a network hop between them.

## Rules
1. Controllers/handlers do transport concerns only: parse, validate shape, authenticate, delegate, format response.
2. Services own business rules and transaction boundaries. A service method is the unit of atomicity.
3. Repositories own persistence. No business rules in SQL that the domain does not know about.
4. **No external HTTP calls inside a DB transaction.** Ever. -> `transaction-integrity.md`
5. Cross-service money movement uses an explicit pattern: outbox + events, or a saga with compensations. Never a naked chain of HTTP calls that assumes all of them succeed.
6. Every asynchronous consumer is idempotent, because delivery is at-least-once. -> `queues.md`
7. Shared money code (rounding, currency, fee formulas) lives in one module used by everyone, including jobs and admin tools.
8. Read models may be eventually consistent; **authorization and balance checks may not**.
9. Monolith is a legitimate choice. Do not split a system into services to solve a code-organisation problem.

## Layering that survives audits

```
HTTP / GraphQL / gRPC handler      transport, authn, request shape
        ↓
Application service                authorization, transaction boundary, orchestration
        ↓
Domain (entities, money, rules)    invariants, state machine, calculations — no I/O
        ↓
Repository / gateway               DB, cache, provider clients
```

Domain code should be unit-testable with no database and no network. If your fee calculation needs a DB connection, it is in the wrong layer.

## Consistency patterns for money

| Situation | Pattern |
| --- | --- |
| Two rows in one DB must change together | Single DB transaction |
| DB write + message must both happen | Transactional outbox, relay publishes after commit |
| DB write + external provider call | Reserve/pending row → call provider → confirm; reconcile unknowns |
| Multi-service money movement | Saga with explicit compensating transactions and a state machine |
| Cross-DB "atomicity" | Does not exist. Design for eventual consistency with reconciliation |

The transactional outbox is the default answer for "how do I publish an event only if the transaction committed":

```sql
BEGIN;
  UPDATE wallets SET ... WHERE ...;
  INSERT INTO ledger_entries ...;
  INSERT INTO outbox_events (id, aggregate_id, type, payload, created_at) VALUES (...);
COMMIT;
-- separate relay reads outbox_events, publishes, marks sent, retries safely
```

## Microservices: only with these in place
- Each service owns its data; no cross-service DB access.
- Idempotent APIs and consumers everywhere.
- Correlation id propagated across every hop.
- A reconciliation job that can detect and report divergence between services.
- A documented compensation for every money-moving step.

Without those, a distributed fintech system reliably loses money in ways nobody notices for months.

## Common mistakes
- Balance mutation logic duplicated in a service, a job and an admin script — three formulas that drift.
- Business rules in ORM lifecycle hooks, invisible at the call site and skipped by bulk operations.
- Publishing an event before commit, so consumers act on a transaction that rolls back.
- A saga with no compensation for step 3, discovered during an outage.
- Splitting wallet and ledger into separate services with no reconciler.
- Adding a new HTTP client/ORM/queue library because it is more familiar.

## Review checklist
- [ ] Change sits in the layer the project already uses for this concern
- [ ] Exactly one component owns each financial fact being written
- [ ] Transaction boundary explicit and free of network calls
- [ ] Consistency model named for this flow (strong / eventual + reconciler / saga)
- [ ] Events published via outbox or otherwise guaranteed post-commit
- [ ] Consumers idempotent
- [ ] Shared money helpers reused, not re-implemented
- [ ] No new competing framework/library introduced
