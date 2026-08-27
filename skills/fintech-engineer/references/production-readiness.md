# Production Readiness

## Purpose
The gate a fintech feature must pass before it is called done. Use it as a literal checklist for HIGH and CRITICAL changes.

## Rule
**"It works on my machine and the tests pass" is not readiness.** Every unchecked item below is either completed, or explicitly waived with a stated reason and owner. Never mark an item done that you did not verify.

## The gate

### 1. Financial correctness
- [ ] Exact money types end to end (DB, driver, model, API, UI)
- [ ] Currency explicit on every amount; no cross-currency arithmetic
- [ ] Rounding mode and step defined, applied once, documented, boundary-tested
- [ ] Fee/tax/commission formulas obtained from the business, versioned, stored per record
- [ ] Ledger entries balance for every transaction group
- [ ] Derived balance matches stored balance
- [ ] Reconciliation impact considered and handled

### 2. Correctness under failure
- [ ] Atomicity: all-or-nothing writes verified by a forced mid-transaction failure test
- [ ] No external I/O inside a database transaction
- [ ] Concurrency: parallel test proves no overdraft, no duplicate, no lost update
- [ ] Idempotency: DB-enforced, replay returns the original result, tested sequentially and concurrently
- [ ] Provider timeout leaves a resolvable state, never a guess
- [ ] Partial failure paths defined for every boundary crossing
- [ ] Retry policy correct: safe operations only, same key, bounded, jittered

### 3. Security
- [ ] Authentication required; assurance level correct for the action
- [ ] Authorization enforced server-side, per resource, including nested objects
- [ ] IDOR test exists for every id-accepting endpoint
- [ ] Input validated and normalized at every entry point, including jobs and webhooks
- [ ] Mass assignment prevented; server recomputes every amount it can
- [ ] Rate limits on auth, OTP, payment, payout, export
- [ ] Webhooks: signature, timestamp, dedupe, amount verification
- [ ] Secrets absent from code, logs and client bundles
- [ ] No PII or sensitive data in logs, errors, analytics or exports

### 4. Data
- [ ] Constraints enforce the invariants (non-negative, unique, FK, status)
- [ ] Indexes support the actual query patterns
- [ ] Migration is expand/contract, reversible, tested at production scale
- [ ] Backfill batched, verified, resumable
- [ ] No delete path on financial records
- [ ] Backup taken before any migration touching money

### 5. Operability
- [ ] Structured logs with correlation ids at every stage
- [ ] Audit records for every financial and security event, written in the same transaction
- [ ] Metrics by count **and value**, per status and provider
- [ ] Alerts defined, including absence-of-event alerts, each with a runbook
- [ ] Stuck-state detection and resolution path
- [ ] Feature flag or kill switch for the new path

### 6. Testing
- [ ] Unit tests for money math and rules, exact assertions
- [ ] Integration tests against a real database including rollback and constraints
- [ ] Concurrency and idempotency tests
- [ ] Provider failure/timeout tests
- [ ] Authorization tests
- [ ] Regression surface enumerated; full suite run
- [ ] **Tests actually executed** — command and result reported

### 7. Deployment
- [ ] Backward compatible with the currently deployed version and with old mobile clients
- [ ] Deploy order documented (schema-first vs code-first)
- [ ] Rollback plan for both code and data, tested
- [ ] Configuration and secrets present in the target environment
- [ ] Provider configured for the right mode (sandbox/live), asserted at startup

### 8. Documentation
- [ ] Decision note for CRITICAL changes: why, assumptions, failure behaviour, idempotency and concurrency strategy, testing, migration impact -> `../templates/decision-note.md`
- [ ] API changes documented, including deprecations
- [ ] Runbook for the new failure modes
- [ ] Open questions labelled `ASSUMED` / `UNKNOWN` with owners

## Reporting honestly
When you hand the work over, state:
1. What you ran and what it proved.
2. What you could not verify and why.
3. Which items are waived and by whose decision.

Never write "production ready" or "fully tested" as a summary sentence unless every item above is genuinely satisfied. Where they are not, say which ones and let the human decide.

## Common mistakes
- Treating the checklist as documentation to fill in after shipping.
- Marking "tests pass" without running them.
- Skipping the rollback plan because the change "can't fail".
- Deploying a schema change and the code that requires it in one release.
- Shipping without alerting, then discovering the failure from a customer.
- Waiving items silently instead of surfacing them.
