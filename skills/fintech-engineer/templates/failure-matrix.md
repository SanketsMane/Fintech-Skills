# Failure Matrix — <flow name>

> One row per boundary crossing, per failure mode. Reference: `../references/impact-analysis.md`

**Flow:** <e.g. merchant withdrawal>
**Boundaries crossed:** <DB, payout provider, queue, notification service>

---

## Boundary: <name, e.g. payout provider>

| # | Failure | Likelihood | Current behaviour | Required behaviour | Money state after | Detection | Recovery | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Connection refused (never reached them) | | | Safe to retry, same key | Held, unchanged | | | |
| 2 | Timeout (outcome unknown) | Certain | | State = UNKNOWN, hold retained | Held | Reconciler | Status query | |
| 3 | 5xx response | | | Treat as UNKNOWN | Held | | | |
| 4 | Business rejection (4xx) | | | Terminal FAILED, release hold | Returned | Immediate | None needed | |
| 5 | Success, our DB write fails | | | Recoverable; reconcile | Left the platform | Reconciler | Apply terminal state | |
| 6 | Success but amount differs from request | | | Do not process; flag | Held | Amount check | Manual | |
| 7 | Duplicate response to a retry | | | Provider dedupes; verify | Unchanged | | | |
| 8 | Late webhook after our timeout resolution | | | Guarded transition; no-op if terminal | Unchanged | | | |

## Boundary: database

| # | Failure | Current | Required | Money state | Detection | Recovery |
| --- | --- | --- | --- | --- | --- | --- |
| 9 | Crash mid-transaction | | Full rollback | Unchanged | | |
| 10 | Constraint violation | | Typed error, no partial write | Unchanged | | |
| 11 | Deadlock | | Bounded retry of the whole transaction | Unchanged | | |
| 12 | Connection lost after COMMIT sent | | Outcome unknown to us; idempotent replay resolves | Committed | | |

## Boundary: queue / consumer

| # | Failure | Current | Required | Money state | Detection | Recovery |
| --- | --- | --- | --- | --- | --- | --- |
| 13 | Message delivered twice | Certain | Idempotent consumer, one effect | Unchanged | | |
| 14 | Message delivered out of order | | Stale event ignored | Unchanged | | |
| 15 | Consumer crashes mid-processing | | Redelivery; safe replay | | | |
| 16 | Message exhausts retries | | DLQ + alert | | | |

## Concurrency

| # | Scenario | Current | Required | Proof |
| --- | --- | --- | --- | --- |
| 17 | N identical requests in parallel | | Exactly one effect | Test: | |
| 18 | N different requests on one wallet | | No overdraft; ledger balances | Test: | |
| 19 | Webhook and poll resolve simultaneously | | One transition wins; one no-op | Test: | |

---

## Unresolved rows
> Any row above with an unknown "current behaviour" is a blocker for a HIGH/CRITICAL change. List them here with an owner.

| Row | Question | Owner |
| --- | --- | --- |
