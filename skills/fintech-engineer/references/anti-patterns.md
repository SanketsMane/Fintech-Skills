# Anti-Patterns

## Purpose
A dense list of things that are wrong in a financial system, with what to do instead. Use it as a scan list during implementation and review.

---

## Money representation
| Anti-pattern | Instead |
| --- | --- |
| `float`/`double`/JS `number` for amounts | Integer minor units or exact decimal |
| `parseFloat(req.body.amount)` | Parse to an exact type, validate, reject on precision loss |
| Bare amount with no currency | Amount + ISO 4217 currency together |
| Rounding at display *and* at storage | Round once, at a defined step; store the result |
| `Math.abs(a - b) < 0.01` for equality | Exact comparison of exact types |
| `amount * 1.025` for a fee | Multiply by basis points, divide last, round once |
| Currency inferred from the user's country | Currency stored on the record |

## Transactions and concurrency
| Anti-pattern | Instead |
| --- | --- |
| `if (balance >= amount) { balance -= amount; save() }` | Atomic `UPDATE ... WHERE available >= :amount`; check rowCount |
| HTTP call inside a DB transaction | Reserve → commit → call → confirm in a second transaction |
| Ignoring the affected row count | Always check; zero rows means someone else won |
| Application-level mutex in a scaled service | Database-level guarantee |
| `SERIALIZABLE` with no retry loop | Implement bounded retry on serialization failure |
| Locking rows in call order | Fixed global order (e.g. ascending id) |
| Long transaction spanning the request | Short, tight transaction around the atomic work only |

## Idempotency
| Anti-pattern | Instead |
| --- | --- |
| `SELECT` then `INSERT` to detect duplicates | Insert and handle the unique violation |
| Idempotency keys in Redis only | Database table with a unique constraint |
| Ignoring the request body on a key replay | Compare a body hash; 409 on mismatch |
| New idempotency key on retry | Same key for every attempt |
| Relying on `PUT` semantics | Explicit idempotency for money operations |

## Ledger and balances
| Anti-pattern | Instead |
| --- | --- |
| Balance column as the only truth | Double-entry ledger; balance reconciled against it |
| `UPDATE wallet SET balance = :computed` | Relative, guarded update |
| Editing a ledger entry to fix a mistake | Compensating entry |
| Credit with no counter-account | Every credit debits a real system account |
| Overwriting a balance to clear a drift alert | Investigate; correct via audited adjustments |
| Soft-delete on transactions | Never delete; use status and reversals |

## External providers
| Anti-pattern | Instead |
| --- | --- |
| Timeout treated as failure | `UNKNOWN` state + status query + reconciliation |
| Blind retry of a payout | Query state first; retry only with a honoured idempotency key |
| Trusting the client's "payment succeeded" | Verify server-side before crediting |
| `default: FAILED` in status mapping | Explicit branch + alert on unknown values |
| Provider DTOs in your API responses | Adapter to your own domain model |
| Failing over to a second PSP after a timeout | Fail over only before the call or after a confirmed terminal failure |
| No timeout configured | Explicit connect and read timeouts everywhere |

## Webhooks
| Anti-pattern | Instead |
| --- | --- |
| Verifying the signature on a re-serialized body | Verify on the raw bytes |
| `signature === expected` | Constant-time comparison |
| No event dedupe | Unique constraint on the provider event id |
| Crediting the amount from the payload | Match against your own record first |
| 500 on an unknown event type | Log and 200 |
| Processing synchronously in the handler | Persist, ack fast, process asynchronously |

## Security
| Anti-pattern | Instead |
| --- | --- |
| `userId` taken from the request body | From the authenticated principal only |
| Role check without ownership check | Scope the query by principal |
| Frontend route guards as security | Server-side enforcement |
| `cors({ origin: true, credentials: true })` | Exact origin allowlist |
| Mass-assignable update | Explicit DTO allowlist |
| Client-supplied price/fee/total | Server recomputes and rejects mismatch |
| Tokens in `localStorage` | HttpOnly cookies or secure native storage |
| Secrets with a hardcoded fallback | Fail fast at startup |
| MFA enforced in the UI only | Enforced server-side per endpoint |
| Detailed decline reasons | Generic messages; details in logs |

## Errors and logging
| Anti-pattern | Instead |
| --- | --- |
| `catch (e) {}` or catch-and-continue | Typed errors, handled or propagated |
| Everything mapped to 500 | Typed taxonomy with correct status and retryability |
| Stack traces to clients | Correlation id to clients, detail to logs |
| Logging the whole request body | Structured fields with central redaction |
| "Something went wrong" on a transfer | State whether money moved and what to do next |
| Business outcomes logged as `error` | Correct log levels; alerts stay meaningful |

## Data and migrations
| Anti-pattern | Instead |
| --- | --- |
| Invariants enforced only in code | Database constraints |
| `ON DELETE CASCADE` through financial tables | `RESTRICT`; never delete money records |
| In-place money column type change | Expand → backfill → verify → switch → contract |
| Single `UPDATE` over millions of rows | Batched, resumable, rate-limited backfill |
| Free-text status column | Constrained enum or lookup table |
| Migration tested only on an empty local DB | Test at production scale with timings |

## Process
| Anti-pattern | Instead |
| --- | --- |
| Editing a money flow after reading one file | Full discovery and impact analysis |
| "It compiles, it's done" | Run tests; state what is unverified |
| Claiming "fully tested" without running tests | Report the exact command and result |
| Unrequested rewrite of working code | Propose; do not perform |
| Inventing provider or regulatory behaviour | Verify, or label `ASSUMED`/`UNKNOWN` |
| Skipping analysis because the diff is small | Risk class comes from the blast radius, not the line count |
| Deleting a failing test to go green | Understand it; update only if the change was intentional |

## Jobs and queues
| Anti-pattern | Instead |
| --- | --- |
| Scheduler running on every instance | DB-backed claim, unique per period |
| Publishing an event before commit | Transactional outbox |
| Non-idempotent consumer | Dedupe key with a unique constraint |
| Unmonitored DLQ | Alerting and a drain procedure |
| Job with no run record | Persisted runs + absence alerting |
| Expiring "stuck" transactions without checking the provider | Query first, then transition |

---

## How to use this file
During implementation and review, scan the left column against the diff. Any match is either a defect to fix or a deliberate, documented exception. Anything on the Money, Transactions, Idempotency, Ledger or Security tables is a blocker on a CRITICAL path.
