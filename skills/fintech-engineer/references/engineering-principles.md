# Engineering Principles

## Purpose
The standing standards for every change in a financial system. When another reference conflicts with something here, this file wins.

## Principles

1. **Money is a liability, not a value.** Every unit in your system belongs to someone. A wrong number is somebody's real loss.
2. **Correctness over throughput, always.** A slower system that is right beats a fast one that occasionally credits twice.
3. **Design for the failure, not the happy path.** The happy path is 5% of the engineering. Timeouts, duplicates, partial failures and concurrency are the other 95%.
4. **Every outcome must be knowable.** After any failure you must be able to answer: did money move? For how much? Where is it now? If the code cannot answer that, the design is wrong.
5. **Prefer detectable failure over silent corruption.** A hard error at 2am is recoverable. A rounding drift discovered in six months is not.
6. **The database enforces invariants, not the application.** Application checks are advisory; constraints are law.
7. **Reversibility beats cleverness.** Prefer changes that can be rolled back, flags that can be flipped, and migrations that can be reversed.
8. **Boring, explicit code.** No implicit conversions, no magic, no clever one-liners on a money path. Someone will read this during an incident.
9. **Match the codebase.** Consistency with existing patterns is worth more than your preferred pattern.
10. **Small, reviewable changes.** A large diff on a money path is unreviewable and therefore unsafe.

## Rules

### Risk classification gates the process
| Class | Analysis required |
| --- | --- |
| LOW | Read the file and callers. Implement. |
| MEDIUM | Module + callers + tests read. Blast radius named. |
| HIGH | Discovery + written impact analysis + failure matrix + test plan. |
| CRITICAL | HIGH + idempotency + concurrency + reconciliation impact + rollback, written down. |

Take the higher class when in doubt. Never lower it because the diff is small. Never apply CRITICAL ceremony to a copy change.

### Non-negotiables
- Exact money types. Explicit currency. Explicit, single rounding step.
- Atomic balance mutation; DB-enforced non-negative where the product requires it.
- Idempotency on every money-moving operation, backed by a unique constraint.
- No external I/O inside a database transaction.
- Server-side, per-resource authorization on every request.
- Append-only ledger and audit trail.
- Typed errors: retryable vs terminal, internal vs user-safe.
- Structured logs with correlation ids and no secrets or PII.
- Reversible migrations, safe with the previous version still running.

### Evidence labels
Mark every non-obvious claim `CONFIRMED` (with file:line), `ASSUMED` (with the consequence if wrong), or `UNKNOWN` (must be checked by a human). Never fill an UNKNOWN with a plausible guess — particularly for provider behaviour or regulation.

### Completion honesty
- "It compiles" is not verification. Neither is one happy-path run.
- Report exactly which commands you ran and what they covered.
- Explicitly list what remains unverified. Never claim tests you did not execute.

### Scope discipline
- Fix what was asked. Report what else you found; do not silently expand.
- No rewrites without agreement. Targeted, backward-compatible changes by default.
- Never weaken a security control, drop a constraint, or skip a test to make something pass.

## Common mistakes
- Treating a fintech ticket like a CRUD ticket: read row, mutate, respond.
- Using "the tests pass" as proof of financial correctness when no test covers duplicates or concurrency.
- Adding a second money representation (floats in a new service) next to an existing correct one.
- Reasoning about a flow from a single file's contents.
- Presenting an assumption about a payment provider as fact.
- Confusing "no error returned" with "the operation succeeded."

## Implementation guidance
Open every money-touching change with a short frame — it takes 60 seconds and prevents most defects:

```
Requirement:  Merchant withdraws available balance to a bank account.
Money moves:  wallet.available -> payout provider -> merchant bank. Irreversible once submitted.
Risk class:   CRITICAL
Actors:       merchant (owner only), admin (approve), system (webhook)
Unknowns:     payout provider retry semantics (UNKNOWN - check client + vendor docs)
```

## Review checklist
- [ ] Risk class stated and appropriate
- [ ] Money exact, currency explicit, rounding defined once
- [ ] Atomicity, concurrency and idempotency addressed for HIGH/CRITICAL
- [ ] Authorization verified server-side per resource
- [ ] Failure modes enumerated, including unknown-outcome timeouts
- [ ] Audit trail and structured logging present, no sensitive data
- [ ] Tests written and actually run; unverified items listed
- [ ] Rollback path exists
- [ ] Claims labelled CONFIRMED/ASSUMED/UNKNOWN
