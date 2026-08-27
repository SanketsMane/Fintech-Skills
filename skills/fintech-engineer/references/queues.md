# Queues and Messaging

## Purpose
Move work off the request path without losing it, duplicating it, or processing it out of order in a way that corrupts money.

## The three guarantees you must assume
1. **At-least-once delivery** — every consumer must be idempotent.
2. **No global ordering** — unless you partition by key, and even then only within a partition.
3. **Messages can be delayed arbitrarily** — a message from an hour ago may arrive after a newer one.

Design as if all three are true, because on every real broker at least two of them are.

## Rules

1. **Every consumer is idempotent**, keyed by message id or business key, enforced by a unique constraint. -> `idempotency.md`
2. **Publish only after commit** — transactional outbox. Never publish inside the transaction (the message may describe a rolled-back state) and never before it.
3. **Messages carry a business key, an event id, a timestamp, a schema version and the correlation id** — never a whole entity graph, and never secrets or PII.
4. **Order-sensitive work is partitioned by the entity key** (wallet id, account id) so events for one entity are handled in order by one consumer.
5. **Handle out-of-order explicitly**: compare event timestamps/sequence and ignore stale events; never regress a terminal state.
6. **Bounded retries then DLQ.** The DLQ is monitored, alertable and drainable, with the original message and the failure reason.
7. **Visibility timeout longer than p99 processing time**, otherwise the broker redelivers while you are still working.
8. **Poison-message handling**: a message that always fails must not block the partition forever — move it aside after N attempts.
9. **Do not put money movement in a fire-and-forget queue** without a durable record on the sending side. The database row is the truth; the message is a trigger.
10. **Consumers must be safe to run in parallel** and safe to replay from any point.

## Transactional outbox

```sql
CREATE TABLE outbox_events (
  id             BIGSERIAL PRIMARY KEY,
  aggregate_type TEXT NOT NULL,
  aggregate_id   TEXT NOT NULL,
  event_type     TEXT NOT NULL,
  payload        JSONB NOT NULL,
  correlation_id TEXT NOT NULL,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  published_at   TIMESTAMPTZ
);
CREATE INDEX ix_outbox_unpublished ON outbox_events (id) WHERE published_at IS NULL;
```
```ts
// inside the business transaction
await tx.insert('outbox_events', { aggregate_type: 'payout', aggregate_id: payout.id,
  event_type: 'payout.succeeded', payload, correlation_id });

// separate relay process
const rows = await db.query(
  `SELECT * FROM outbox_events WHERE published_at IS NULL ORDER BY id LIMIT 100 FOR UPDATE SKIP LOCKED`);
for (const r of rows) { await broker.publish(r.event_type, r.payload, { messageId: String(r.id) });
                        await db.query(`UPDATE outbox_events SET published_at = now() WHERE id = $1`, [r.id]); }
```
This gives at-least-once publication with no lost events; consumers deduplicate.

## Idempotent consumer

```ts
async function handle(msg: Message) {
  try {
    await db.insert('processed_messages', { message_id: msg.id, handler: 'creditWallet' });  // UNIQUE(message_id, handler)
  } catch (e) {
    if (isUniqueViolation(e)) return ack(msg);            // already processed
    throw e;
  }
  await db.transaction(async tx => {
    const applied = await tx.execute(
      `UPDATE payouts SET status='SUCCEEDED' WHERE id=$1 AND status='PROCESSING'`, [msg.payoutId]);
    if (applied.rowCount === 1) await creditWallet(tx, msg);
    await tx.execute(`UPDATE processed_messages SET completed_at = now() WHERE message_id=$1`, [msg.id]);
  });
  ack(msg);
}
```

## Choosing a broker behaviour
- **SQS/RabbitMQ**: at-least-once, no ordering unless FIFO/consistent hashing; visibility timeout semantics.
- **Kafka**: ordering per partition, offsets committed by the consumer — commit **after** processing, or you lose messages on crash.
- **Redis lists/streams**: acceptable for low-criticality work; understand persistence guarantees before putting money events on it.
- **Database-backed queue** (`SELECT ... FOR UPDATE SKIP LOCKED`): often the best choice for money workflows — transactional with your data, easy to reason about, no dual-write problem.

## Common mistakes
- Publishing the event before the transaction commits, so consumers act on data that never existed.
- Non-idempotent consumer plus a redelivery — a double credit.
- Committing the Kafka offset before processing.
- Message carrying the amount, and the consumer trusting it instead of re-reading the record.
- Unmonitored DLQ accumulating failed money events for weeks.
- Visibility timeout of 30s on a job that takes 45s, guaranteeing duplicates.
- Assuming FIFO ordering across partitions.
- Retrying a poison message forever, blocking every subsequent message for that entity.
- Putting PII or card data in message payloads that are retained by the broker.

## Review checklist
- [ ] Outbox (or equivalent) guarantees publish-after-commit
- [ ] Every consumer idempotent with a DB-enforced dedupe key
- [ ] Partitioning matches ordering requirements
- [ ] Stale/out-of-order events detected and ignored safely
- [ ] Retries bounded; DLQ monitored, alertable and drainable
- [ ] Visibility timeout > p99 processing time
- [ ] Offsets/acks committed after successful processing
- [ ] Payloads carry keys and versions, not entities, secrets or PII
- [ ] Consumers safe under parallelism and replay
