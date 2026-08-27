# Production Readiness — <feature name>

> Copy, complete honestly, attach to the PR. Every unchecked box is either done or explicitly waived with a named owner.
> Reference: `../references/production-readiness.md`

**Risk class:** **Author:** **Date:**

---

## Financial correctness
- [ ] Exact money types end to end (DB → driver → model → API → UI)
- [ ] Currency explicit on every amount; no cross-currency arithmetic
- [ ] Rounding mode and step defined, applied once, documented, boundary-tested
- [ ] Fee/tax/commission rules obtained from the business, versioned, stored per record
- [ ] Ledger entries balance per transaction group
- [ ] Derived balance matches stored balance
- [ ] Reconciliation impact handled

## Correctness under failure
- [ ] Atomicity verified by a forced mid-transaction failure test
- [ ] No external I/O inside a database transaction
- [ ] Concurrency proven safe by a parallel test against a real database
- [ ] Idempotency DB-enforced; replay returns the original result
- [ ] Provider timeout leaves a resolvable state, never a guess
- [ ] Retry policy: safe operations only, same key, bounded, jittered

## Security
- [ ] Authentication required; assurance level correct
- [ ] Authorization per resource, server-side, including nested objects
- [ ] IDOR test for every id-accepting endpoint
- [ ] Input validated at every entry point (API, jobs, webhooks, imports)
- [ ] Mass assignment prevented; server recomputes every amount it can
- [ ] Rate limits on auth, OTP, payment, payout, export
- [ ] Webhooks: signature, timestamp, dedupe, amount verification
- [ ] No secrets in code, logs or client bundles
- [ ] No PII or sensitive data in logs, errors, analytics or exports

## Data
- [ ] Constraints enforce the invariants
- [ ] Indexes support the real query patterns
- [ ] Migration expand/contract, reversible, tested at production scale
- [ ] Backfill batched, verified, resumable
- [ ] No delete path on financial records
- [ ] Backup taken before any money-touching migration

## Operability
- [ ] Structured logs with correlation ids at every stage
- [ ] Audit records for financial and security events, written transactionally
- [ ] Metrics by count **and value**, per status and provider
- [ ] Alerts defined, including absence-of-event, each with a runbook
- [ ] Stuck-state detection and resolution path
- [ ] Feature flag / kill switch

## Testing
- [ ] Unit tests for money math and rules, exact assertions
- [ ] Integration tests against a real database, including rollback and constraints
- [ ] Concurrency and idempotency tests
- [ ] Provider failure and timeout tests
- [ ] Authorization tests
- [ ] Regression surface enumerated; full suite run
- [ ] **Tests executed** — command and result recorded below

## Deployment
- [ ] Backward compatible with the deployed version and old mobile clients
- [ ] Deploy order documented
- [ ] Rollback plan for code and data, tested
- [ ] Configuration and secrets present in the target environment
- [ ] Provider mode (sandbox/live) asserted at startup

## UI (if applicable)
- [ ] All states implemented: loading, empty, error, processing, success, restricted
- [ ] Pending/processing visually distinct from success on **every** surface
- [ ] Fees/net shown before commitment; review step for irreversible actions
- [ ] Errors state whether money moved
- [ ] Visual QA performed — record what was verified
- [ ] Accessibility: contrast, labels, focus, targets, announcements

---

## Execution record
| Command | Result |
| --- | --- |
| | |

## Not verified
| Item | Why | Owner |
| --- | --- | --- |

## Waivers
| Item | Reason | Approved by |
| --- | --- | --- |

**Verdict:** READY / NOT READY / READY WITH CONDITIONS — <state plainly>
