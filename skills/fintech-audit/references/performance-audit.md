# Performance Audit

## Purpose
Find where the system will fail under load, and where slowness already costs money or trust.

## Scope
Backend throughput and latency, database behaviour, external-call handling, queue and job capacity, and frontend responsiveness. -> `frontend-audit.md` for client-side specifics.

## What to examine

### 1. Database
```bash
grep -rniE "SELECT \*|findAll|findMany|\.find\(\)" src/ | head -30      # unbounded reads
grep -rniE "for .* await|\.map\(async|forEach\(async" src/ | head -30    # N+1 patterns
grep -rniE "CREATE INDEX" migrations/ | wc -l
```
Check:
- Indexes matching the hot queries: transaction list by `(user_id, created_at DESC)`, idempotency lookup, reconciliation by `provider_ref`, settlement by `(merchant_id, cycle)`.
- N+1 on transaction lists (a list of 50 rows issuing 50 queries for counterparties).
- Unbounded exports and reports loaded into memory.
- Connection pool size vs concurrency; is the pool the actual bottleneck?
- Long-running transactions holding locks (especially any with a network call inside — also a correctness finding). -> `transaction-audit.md`
- Queries executed against a replica where lag could matter.

### 2. Locking and contention
- Which rows are the hot spots? A single system/clearing wallet updated by every transaction serializes the whole platform.
- Is there a global counter, a single-row sequence table, or a shared "platform balance" row on the write path?
- Lock ordering and expected wait times under peak load.

This is the most common fintech scaling wall: correctness achieved by locking one shared row, which then caps throughput.

### 3. External calls
- Are provider calls in the request path, or deferred?
- Timeouts set? Are they shorter than the client's timeout?
- Is there a circuit breaker and a bulkhead, so one slow provider does not exhaust the worker pool?
- Is there polling where push would do (status polling every second across thousands of transactions)?

### 4. Queues and jobs
- Consumer concurrency vs producer rate — will the queue drain?
- Is the settlement/reconciliation job's runtime growing linearly with data, with no bounding?
- Batch sizes; commit frequency; memory profile of the largest job.
- DLQ growth.

### 5. Caching
- Is anything cached that should not be (balances for decisions)? -> `financial-logic-audit.md`
- Is anything not cached that obviously should be (currency metadata, bank lists, fee schedules by version)?
- Stampede protection on hot keys?

### 6. Measurement
- Are there latency and throughput metrics per flow, or only aggregate?
- Are p95/p99 tracked, or only averages? (Averages hide the failures.)
- Has load testing been done against realistic data volumes?

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Provider call inside a DB transaction | HIGH (correctness and performance) |
| Single hot row serializing all money movement | HIGH |
| No timeout on external calls | HIGH |
| Unbounded query/export that will OOM at scale | HIGH |
| Missing index on a hot financial query | MEDIUM–HIGH |
| N+1 on the transaction list | MEDIUM |
| Job runtime growing unbounded | MEDIUM |
| Tight polling instead of push | MEDIUM |
| No p95/p99 instrumentation | MEDIUM |
| Missing cache on static reference data | LOW |

## Rules
1. Tie every finding to a **trigger condition**: "at ~200 concurrent withdrawals" or "once the transactions table exceeds ~10M rows". A performance finding without a threshold is not actionable.
2. Do not optimize speculatively — report the bottleneck with reasoning, not a rewrite.
3. Distinguish measured findings from reasoned ones. If you have no profiling data, say the finding is reasoned from the code.
4. Correctness beats throughput: never recommend removing a lock or a constraint for speed. Recommend a design that is both correct and faster (conditional updates instead of locks, per-account rows instead of a global row).

## Common mistakes
- Reporting "add caching" with no analysis of what and why.
- Recommending removal of locking to improve throughput.
- Micro-optimizing application code while a missing index costs 2 seconds per request.
- Reporting an N+1 that the ORM already batches.
- Ignoring the job/queue side, where scaling problems usually appear first in fintech.
- Presenting a reasoned finding as a measured one.

## Checklist
- [ ] Hot query patterns identified and index coverage verified
- [ ] N+1 and unbounded reads identified
- [ ] Lock contention and hot rows analysed
- [ ] External calls: placement, timeouts, breakers, polling
- [ ] Queue and job capacity assessed; DLQ growth checked
- [ ] Cache correctness and coverage reviewed
- [ ] Instrumentation for p95/p99 per flow
- [ ] Each finding carries a trigger threshold
- [ ] Measured vs reasoned findings labelled
