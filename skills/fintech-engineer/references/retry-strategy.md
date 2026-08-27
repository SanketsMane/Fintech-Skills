# Retry Strategy

## Purpose
Retry the things that are safe to retry, in a way that recovers from transient failure without amplifying an outage or duplicating money movement.

## Principles
- **Retry safety is a property of the operation, not of the error.** Establish idempotency first, then retry.
- A retry storm is an outage you caused. Backoff, jitter and budgets are mandatory.
- **Never blindly retry a money movement.** Query the current state, then decide.

## The decision tree

```
Did the operation reach the provider?
├─ Definitely not (connection refused, DNS failure, TLS error)   -> safe to retry
├─ Definitely yes and it FAILED with a business code (declined, insufficient funds)
│                                                                -> do NOT retry, terminal
├─ Definitely yes and it SUCCEEDED                               -> do not retry, record it
└─ UNKNOWN (timeout, 5xx, connection reset mid-response)
       └─ Is the operation idempotent with a key the provider honours?
            ├─ Yes -> retry with the SAME key (safe: provider dedupes)
            └─ No  -> DO NOT retry. Query status / reconcile. Escalate if unresolvable.
```

## Rules

1. **Reads are freely retryable**; writes are retryable only with idempotency.
2. **Exponential backoff with full jitter** — never fixed intervals, never synchronized retries.
3. **Bounded attempts** (typically 3–5) and a total time budget; after that, hand off to reconciliation or a DLQ.
4. **Only retry retryable error classes**: network failures, 429 (respect `Retry-After`), 502/503/504, explicit provider "try again" codes. Never 400/401/403/422.
5. **Same idempotency key on every attempt.** A new key on retry is a new operation — the classic double-payment bug.
6. **Retry budgets**: cap the proportion of traffic that is retries (e.g. 10%). Beyond that, fail fast and open the circuit. -> `circuit-breakers.md`
7. **Do not retry inside a database transaction**, and do not hold locks across retries.
8. **Client-side and server-side retries must not compound.** If the mobile app retries and the gateway retries and the service retries, one user action becomes 27 provider calls.
9. **Record every attempt** (attempt number, error, duration) on the transaction for diagnosis and reconciliation.
10. **After exhaustion on a money path**: set the state to unknown/needs-reconciliation, alert, and leave it for resolution — never mark it failed by assumption.

## Implementation guidance

```ts
const RETRYABLE = new Set(['ECONNRESET','ETIMEDOUT','ECONNREFUSED','EAI_AGAIN']);

async function withRetry<T>(fn: (attempt: number) => Promise<T>, opts = { max: 4, baseMs: 200, capMs: 5000, budgetMs: 20000 }) {
  const start = Date.now();
  let lastErr: unknown;
  for (let attempt = 1; attempt <= opts.max; attempt++) {
    try { return await fn(attempt); }
    catch (err: any) {
      lastErr = err;
      const retryable = RETRYABLE.has(err.code) || [429, 502, 503, 504].includes(err.status);
      if (!retryable || attempt === opts.max) throw err;
      const exp = Math.min(opts.capMs, opts.baseMs * 2 ** (attempt - 1));
      const delay = Math.floor(Math.random() * exp);                 // full jitter
      const retryAfter = Number(err.headers?.['retry-after']) * 1000;
      const wait = Number.isFinite(retryAfter) && retryAfter > 0 ? retryAfter : delay;
      if (Date.now() - start + wait > opts.budgetMs) throw err;
      await sleep(wait);
    }
  }
  throw lastErr;
}
```

Money-safe usage:
```ts
// SAFE: same key every attempt, provider dedupes
await withRetry(() => psp.createPayout(payload, { idempotencyKey: payout.id }));

// UNSAFE: never do this
await withRetry(() => psp.createPayout(payload, { idempotencyKey: uuid() }));
```

Resolving an unknown outcome (instead of retrying the write):
```ts
async function resolveUnknown(payout: Payout) {
  const remote = await withRetry(() => psp.fetchPayout(payout.providerRef ?? payout.id));  // read: safe
  switch (remote.status) {
    case 'SUCCEEDED': return applySuccess(payout, remote);      // guarded transition
    case 'FAILED':    return applyFailure(payout, remote);      // release hold
    default:          return scheduleRecheck(payout);           // still unknown: back off and check again
  }
}
```

## Queue and job retries
- Consumers retry with backoff and a max delivery count, then move to a DLQ with the full context.
- The DLQ must be monitored and drainable — an unmonitored DLQ is silent data loss. -> `queues.md`
- Scheduled jobs that failed must be resumable and idempotent, not re-run from scratch over already-processed rows.

## Common mistakes
- Retrying a payout on timeout with a fresh key — paying twice.
- Fixed-interval retries from thousands of clients, synchronizing into a thundering herd.
- Retrying 400/422 forever.
- Retry logic inside a transaction, holding a row lock for 30 seconds.
- Ignoring `Retry-After` on 429 and retrying immediately.
- Retries nested at three layers, multiplying attempts.
- Marking a transaction failed after exhausting retries when the outcome is unknown.
- No record of attempts, so an investigation cannot tell whether the provider was called once or four times.

## Review checklist
- [ ] Retry safety established per operation, not per error
- [ ] Exponential backoff with jitter; `Retry-After` respected
- [ ] Bounded attempts and a total time budget
- [ ] Same idempotency key across attempts
- [ ] Only retryable classes retried
- [ ] No retries inside transactions or while holding locks
- [ ] Layered retries audited so they do not compound
- [ ] Unknown outcomes resolved by status query, not by re-writing
- [ ] Attempts recorded; exhaustion alerts and hands off to reconciliation
- [ ] DLQ monitored and drainable
