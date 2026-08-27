# Concurrency

## Purpose
Make financial operations correct when many of them run at the same time on the same data — which is the normal condition in production, not an edge case.

## Principles
- **Single-threaded reasoning is the default failure mode.** Every handler runs N times in parallel.
- Correctness under concurrency comes from the database, not from application locks, unless the application lock is distributed and fenced.
- The cheapest correct answer is usually a single atomic conditional `UPDATE`. Reach for locks only when you need to read-then-decide.
- Every lock is a queue. Hold it for microseconds, never across I/O.

## The four workable strategies

### 1. Atomic conditional update (preferred)
No lock, no read, no race. The database evaluates the condition and the write together.
```sql
UPDATE wallets
   SET available_minor = available_minor - $1, updated_at = now()
 WHERE id = $2 AND available_minor >= $1;
-- rowCount = 0 -> insufficient funds (or wallet missing). Never assume success.
```
Use when the decision depends only on the row being written.

### 2. Pessimistic lock (`SELECT ... FOR UPDATE`)
When you must read several values, compute, then write.
```sql
BEGIN;
  SELECT available_minor, daily_spent_minor FROM wallets WHERE id = $1 FOR UPDATE;
  -- compute in application
  UPDATE wallets SET ... WHERE id = $1;
COMMIT;
```
Rules: lock only the rows you need; always inside a transaction; consistent lock ordering across the codebase; `FOR UPDATE NOWAIT`/`SKIP LOCKED` where a queue-like access pattern fits; set a lock timeout.

### 3. Optimistic locking (version column)
Good for low-contention entities and for detecting lost updates.
```sql
UPDATE payouts SET status = 'SUCCEEDED', version = version + 1
 WHERE id = $1 AND version = $2;
-- 0 rows -> someone else changed it. Reload and re-decide; do not blindly retry a money move.
```

### 4. Serializable isolation
Correct by construction, but **you must implement retry on serialization failure** (Postgres `40001`, MySQL deadlock `1213`). Retries must be safe — i.e. idempotent. Without the retry loop, `SERIALIZABLE` just converts races into user-visible errors.

## Distributed locks
Only when the resource is not a database row (a provider account, a file, a cron run).
- Use Redis `SET key value NX PX ttl` with a unique token; release only if the token matches (Lua compare-and-delete).
- **A Redis lock is not a correctness guarantee.** TTL expiry, failover and GC pauses can hand two holders the same lock. Never rely on it alone to protect money — pair it with a DB constraint or a fencing token.
- Always set a TTL. A lock without a TTL becomes an outage.

## Ordering and deadlocks
- Acquire multiple locks in a fixed order — e.g. `ORDER BY id` when locking two wallets in a transfer.
- Transfers are the classic deadlock: A→B and B→A concurrently. Sort the two account ids and lock the lower first, always.
```ts
const [first, second] = [fromId, toId].sort();
await tx.query('SELECT id FROM wallets WHERE id IN ($1,$2) ORDER BY id FOR UPDATE', [first, second]);
```
- Expect deadlocks anyway; catch the deadlock error code and retry the whole transaction a bounded number of times.

## Where concurrency bugs actually live in fintech
- Balance debit (double spend)
- Limit counters (daily/monthly caps exceeded)
- Coupon/promo redemption counts
- Sequence generation (invoice/receipt numbers)
- Status transitions (two workers both "completing" a payout)
- Wallet creation (two rows for the same user)
- Webhook + polling both resolving the same transaction
- Cron overlap: the previous run still going when the next starts

-> `race-conditions.md` for the concrete scenarios and fixes.

## Rules
1. Never read a balance, compute in application code, and write it back without a lock or a conditional guard.
2. Never enforce a limit with `SELECT SUM(...)` then `INSERT` — use a counter row updated atomically, or a constraint.
3. Never generate sequential numbers with `MAX(id)+1`. Use a DB sequence or a dedicated counter row updated atomically.
4. Every status transition uses a guarded update (`WHERE status = <expected>`).
5. Every unique business fact has a unique index; do not rely on a pre-insert existence check.
6. Every scheduled job takes a lock or uses a DB-backed claim so overlapping runs cannot both process.
7. Retry loops for serialization/deadlock failures are bounded, jittered, and only wrap idempotent work.
8. Connection pool sizing is a concurrency control too: a pool smaller than your lock contention turns into timeouts.

## Testing concurrency (mandatory for CRITICAL changes)
```ts
it('never double spends', async () => {
  await seedWallet({ id: W, availableMinor: 10_000n });
  const results = await Promise.allSettled(
    Array.from({ length: 20 }, () => withdraw({ walletId: W, amountMinor: 10_000n })),
  );
  expect(results.filter(r => r.status === 'fulfilled')).toHaveLength(1);
  expect((await getWallet(W)).availableMinor).toBe(0n);
  expect(await countLedgerEntries(W)).toBe(2);   // one debit, one credit
});
```
Run against a real database. A mocked repository proves nothing about locking.

## Common mistakes
- `if (wallet.balance >= amount) { wallet.balance -= amount; await save(wallet) }`
- Using an in-process mutex in a horizontally scaled service.
- Assuming a single Node.js process is safe because it is single-threaded — `await` yields, and there are N pods anyway.
- `SERIALIZABLE` with no retry handler.
- Redis lock without TTL, or released with `DEL` regardless of owner.
- Locking a parent row to protect a child table's invariant that the DB does not enforce.
- Load-testing only throughput, never correctness under contention.

## Review checklist
- [ ] Every balance/limit/counter mutation is atomic or lock-protected
- [ ] Conditional updates check affected rows
- [ ] Lock ordering fixed and documented for multi-row operations
- [ ] Lock timeouts and deadlock retries in place
- [ ] Distributed locks have TTL, ownership token, and are not the sole money guard
- [ ] Jobs cannot overlap destructively
- [ ] Concurrency test exists against a real DB and asserts exactly-once effect
