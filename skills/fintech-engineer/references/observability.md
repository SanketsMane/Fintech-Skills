# Observability

## Purpose
Be able to answer, in production, within minutes: is money flowing correctly, what is failing, for whom, and where exactly did this specific transaction go.

## Principles
- **Financial observability is different from technical observability.** 200 OK on every request while the success rate of payouts drops to 40% is an outage your dashboards will not show.
- Every signal must be traceable to a single transaction: one correlation id from the client tap to the ledger entry.
- Instrument for the questions you will be asked at 3am, not for vanity metrics.

## The three signals plus one

1. **Logs** — structured, correlated, redacted. -> `logging.md`
2. **Metrics** — rates, latencies, and **money** counters. -> `monitoring.md`
3. **Traces** — end-to-end spans across services and provider calls.
4. **Audit** — who did what to money. -> `audit-logs.md`

## Correlation
Generate a request id at the edge (or accept a client-supplied one, validated), propagate it through every layer, every log line, every queue message, every provider call header, and store it on the transaction record.

```ts
// middleware
const correlationId = req.header('X-Correlation-Id')?.match(/^[\w-]{8,64}$/)?.[0] ?? ulid();
als.run({ correlationId, userId: req.user?.id }, () => next());

// every log automatically carries it
logger.info('payout.initiated', { payoutId, amountMinor: String(amount), currency });

// propagated outward
await psp.createPayout(payload, { headers: { 'X-Correlation-Id': correlationId, 'Idempotency-Key': key } });
```

Store `correlation_id` on transactions, payouts, webhook events and audit records. One id then retrieves the entire story.

## Financial metrics that matter

| Metric | Why |
| --- | --- |
| Transaction count and **value** by type and status | Volume alone hides value shifts |
| Success rate per flow, per provider, per instrument | Provider degradation is invisible in overall uptime |
| p50/p95/p99 duration per flow | Slow payments are failed payments |
| Count and value stuck in PENDING/PROCESSING beyond SLA | Unresolved money |
| Ledger vs balance drift | Must be zero |
| Unmatched reconciliation items (count and value) | Real exposure |
| Clearing/suspense account balances | Should trend to zero |
| Webhook received / processed / failed / unmatched | Silent webhook failure is a classic outage |
| Idempotency replay rate | A spike means client retry storms |
| Provider error rate by code, and timeout rate | Early warning |
| Failed authorization attempts by endpoint | Security signal |
| Refund/chargeback rate and value | Fraud and quality signal |

Emit money metrics as minor-unit integers with a currency label; never as floats.

## Tracing
- One trace per business operation, spanning API → service → DB → provider → webhook processing.
- Tag spans with `transaction_id`, `provider`, `status`, and (for money) the amount as an attribute, never as a metric label with high cardinality.
- Trace the asynchronous continuation: link the webhook processing span back to the originating trace via the stored correlation id.

## Health checks
- **Liveness**: is the process up.
- **Readiness**: can it serve — DB, cache, queue reachable.
- **Business health**: are payments succeeding at a normal rate right now. This is the one that catches real incidents; expose it as a separate, alertable signal, not as an HTTP health endpoint that only checks a socket.

## Common mistakes
- Logging every request but nothing that identifies the transaction.
- Correlation id generated per service instead of propagated, breaking the chain.
- Dashboards showing HTTP status codes only, while payout success silently drops.
- High-cardinality labels (user id, transaction id) on Prometheus metrics, exploding storage.
- Money amounts as floating-point gauges.
- Sampling traces on money paths and losing exactly the failing one.
- No visibility into queue depth, DLQ size or webhook backlog.
- Alerting only on errors, never on the absence of expected events ("no settlements ran today").

## Review checklist
- [ ] Correlation id generated at the edge and propagated everywhere, including providers and queues
- [ ] Correlation id stored on financial records
- [ ] Structured logs with consistent field names and global redaction
- [ ] Money metrics by count and value, per status, per provider
- [ ] Stuck-transaction, drift and reconciliation metrics exposed
- [ ] Traces span the full flow including async continuations
- [ ] Business-health signal separate from liveness/readiness
- [ ] Absence-of-event alerting in place
- [ ] No high-cardinality metric labels; no floats for money
