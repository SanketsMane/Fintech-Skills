# Idempotency

## Purpose
Guarantee that executing the same financial operation more than once produces exactly one effect and returns the same answer. Retries are certain — from clients, load balancers, gateways, queues and providers — so idempotency is not optional.

## Principles
- **Ask of every money-moving handler: "what happens if this runs twice?"** If the answer is not "nothing extra", it is not finished.
- The only reliable enforcement is a **unique constraint in the database**. Application-level checks race.
- Idempotency means same key → same outcome, not merely "no duplicate row".
- A retry with the same key must return the *original* result, including the original transaction id and status.

## Rules

1. Every payment, payout, wallet credit/debit, refund, reversal, settlement and webhook handler is idempotent.
2. **Key source:**
   - Client-supplied `Idempotency-Key` header for user-initiated API calls.
   - Provider event id for webhooks.
   - Message id / business key for queue consumers.
   - Deterministic composite for jobs: `(job_name, entity_id, period)`.
3. **The key is scoped** to the actor and the operation: `(user_id, endpoint, key)`. A key from user A must never return user B's result.
4. **Enforce with a unique index.** Insert first, let the constraint reject the duplicate, then serve the stored response.
5. **Store the request fingerprint** (hash of the canonical body). Same key + different body = `409 Conflict`, never silently serving the old result.
6. **Store the response** (status code + body) so replays are answered identically.
7. **Handle the in-flight case**: a second request arriving while the first is still processing gets `409` (or `425`/retry-after), never a second execution.
8. **Retention** long enough to cover realistic retries: 24h minimum, 7–30 days for money movement, forever for webhook event ids on financial events (or as long as the provider may replay).
9. **Do not use `PUT` semantics as a substitute.** Natural idempotency of the HTTP verb does not make a wallet debit idempotent.
10. **Pass your idempotency key downstream** to the provider so their side dedupes too.

## Implementation guidance

### Schema
```sql
CREATE TABLE idempotency_keys (
  id             BIGSERIAL PRIMARY KEY,
  scope          TEXT        NOT NULL,          -- e.g. 'POST /v1/payouts'
  actor_id       TEXT        NOT NULL,
  key            TEXT        NOT NULL,
  request_hash   TEXT        NOT NULL,
  status         TEXT        NOT NULL,          -- IN_PROGRESS | COMPLETED | FAILED
  response_code  INT,
  response_body  JSONB,
  resource_id    TEXT,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  completed_at   TIMESTAMPTZ,
  CONSTRAINT uq_idem UNIQUE (scope, actor_id, key)
);
```

### Flow
```ts
async function withIdempotency(scope, actorId, key, bodyHash, fn) {
  try {
    await db.insert('idempotency_keys', {
      scope, actor_id: actorId, key, request_hash: bodyHash, status: 'IN_PROGRESS',
    });
  } catch (e) {
    if (!isUniqueViolation(e)) throw e;
    const row = await db.findOne('idempotency_keys', { scope, actor_id: actorId, key });
    if (row.request_hash !== bodyHash) throw new IdempotencyKeyReuse();       // 409
    if (row.status === 'IN_PROGRESS')  throw new RequestInFlight();           // 409 + Retry-After
    return { code: row.response_code, body: row.response_body };              // replay
  }
  try {
    const result = await fn();                       // does the real work
    await db.update('idempotency_keys', { scope, actor_id: actorId, key },
      { status: 'COMPLETED', response_code: 200, response_body: result,
        resource_id: result.id, completed_at: new Date() });
    return { code: 200, body: result };
  } catch (err) {
    // Terminal business failures may be recorded as COMPLETED with the error body,
    // so a retry does not re-attempt. Infrastructure failures should release the key.
    if (isTerminal(err)) { await markFailed(...); throw err; }
    await db.delete('idempotency_keys', { scope, actor_id: actorId, key });
    throw err;
  }
}
```

Decide deliberately whether a *business* failure (insufficient funds) is replayable. Usually it should be recorded so the same key returns the same failure — otherwise a retry after a top-up produces a surprise debit under an old key.

### Natural idempotency (often better than a key table)
Give the operation a unique business identity and let the DB enforce it:
```sql
-- one settlement per merchant per cycle
CREATE UNIQUE INDEX uq_settlement ON settlements (merchant_id, cycle_date);
-- one cashback per user per order
CREATE UNIQUE INDEX uq_cashback ON cashback_credits (user_id, order_id);
-- one wallet credit per provider payment
CREATE UNIQUE INDEX uq_credit_ref ON wallet_credits (provider, provider_payment_id);
```
This is stronger than a key table because it holds even for a job, an admin action or a manual script.

### Webhooks
Dedupe on the provider's event id with a unique constraint, and additionally make the *effect* idempotent (conditional state transition), because some providers re-send with a new event id for the same underlying state.

## Common mistakes
- `SELECT` then `INSERT` to check for duplicates — two concurrent requests both see nothing.
- Storing the idempotency record in Redis only: eviction or a flush re-enables double spending.
- Committing the idempotency record in a *separate* transaction from the effect, so a crash between them permits a replay.
- Ignoring the request body, so the same key with a bigger amount replays the old (small) response while the caller believes the new amount went through — or worse, executes it.
- Scoping the key globally, letting one tenant's key collide with another's.
- Deleting keys after an hour when the mobile client retries for a day.
- Making the handler idempotent but not the downstream provider call.
- Treating `PUT` or "the DB has a primary key" as sufficient.

## Review checklist
- [ ] Every money-moving entry point has a defined key and source
- [ ] Uniqueness enforced by a DB constraint, not application logic
- [ ] Idempotency record written in the same transaction as the effect
- [ ] Request fingerprint compared; mismatch returns 409
- [ ] In-flight duplicates rejected, not queued behind a second execution
- [ ] Original response replayed byte-for-byte on retry
- [ ] Retention covers the longest realistic retry window
- [ ] Key propagated to the external provider
- [ ] Test: fire the same request twice sequentially and twice concurrently; assert exactly one effect
