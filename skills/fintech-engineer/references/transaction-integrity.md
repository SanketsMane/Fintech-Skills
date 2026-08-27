# Transaction Integrity

## Purpose
Guarantee that a set of financial writes either all happen or none do, and that the outcome is knowable when a boundary is crossed.

## Principles
- The database transaction is the only true atomicity primitive available to you. Use it deliberately.
- Atomicity ends at the process boundary. Two systems cannot be atomic; they can only be reconciled.
- A transaction is a lock held. Keep it short, keep it deterministic, keep I/O out.
- If you cannot make it atomic, make it **recoverable**: every intermediate state must be resolvable by a job.

## Rules

1. **Everything that must be consistent goes in one transaction**: balance update, ledger entries, transaction row, idempotency record, limit counters.
2. **No network I/O inside a transaction.** No HTTP, no queue publish, no email, no cache round trip that can block. A provider taking 30s while holding a row lock will take the system down.
3. **No user input waits inside a transaction.**
4. **Acquire locks in a consistent global order** (e.g. ascending account id) to prevent deadlocks.
5. **Check the affected row count** of every conditional update. Zero rows means someone else won — handle it, never assume success.
6. **Publish events after commit**, via a transactional outbox. -> `queues.md`
7. **Errors roll back explicitly.** Never catch inside a transaction and continue as if nothing happened.
8. **Long-running work is split**: reserve inside a transaction, do the slow work outside, confirm in a second transaction.
9. **Set the isolation level intentionally** for money paths; do not rely on the default being sufficient. -> `concurrency.md`
10. **Batch jobs commit per item or per small chunk**, so one bad row does not roll back thousands of correct ones — unless the batch is genuinely one financial event.

## The canonical safe shape for provider-backed money movement

```
TX 1 (atomic, fast):
  - validate + authorize
  - insert transaction row  status = PROCESSING, idempotency_key UNIQUE
  - move funds into a hold / reserve balance (or debit + credit a suspense account)
  - insert ledger entries
COMMIT

OUTSIDE any transaction:
  - call provider with our transaction id as their idempotency/reference key
  - on success / failure / timeout ...

TX 2 (atomic, fast):
  - conditional update: WHERE id = ? AND status = 'PROCESSING'
  - settle the hold (release or convert), insert ledger entries
  - record provider reference and final status
COMMIT

If TX 2 never runs (crash, timeout, unknown): the row stays PROCESSING and the
reconciliation job resolves it against the provider. It is never guessed.
```

This shape is the answer to "what if the DB commits but the provider fails" and "what if the provider succeeds but our DB fails". Both leave a resolvable PROCESSING row rather than lost money.

## Isolation, briefly
- `READ COMMITTED` (Postgres default, MySQL uses `REPEATABLE READ`) does **not** prevent lost updates from read-modify-write.
- `SELECT ... FOR UPDATE` serializes access to specific rows and is the pragmatic default for balance mutation.
- `SERIALIZABLE` gives correctness but requires retry-on-serialization-failure logic — which you must actually write.
- A conditional `UPDATE ... WHERE balance >= amount` is atomic at any isolation level and is often the simplest correct answer.

-> `concurrency.md`, `race-conditions.md`

## Distributed cases

| Need | Do |
| --- | --- |
| DB + event | Transactional outbox |
| DB + provider | Reserve → call → confirm + reconcile |
| Service A + Service B | Saga with compensations and a state machine |
| Two databases | Not atomic. Design compensations and a reconciler |

Two-phase commit across microservices is almost never the right answer in practice; sagas plus reconciliation are.

## Common mistakes
- `await providerClient.charge()` between two DB writes inside a transaction.
- Starting a transaction in a controller and spanning the whole request.
- Assuming the ORM wraps a multi-step service method in a transaction — verify it does.
- Nested transactions that silently become savepoints, so an inner "rollback" does not undo what the caller thinks.
- Catching an error inside a transaction, logging it, and committing partial work.
- Not checking `rowsAffected`, so a no-op update reports success.
- Using a transaction to serialize logic while the actual conflicting update takes a different code path.
- Sending the "payment successful" email inside the transaction — it fires even when the transaction rolls back, or blocks the lock.

## Implementation guidance

```ts
await db.transaction(async (tx) => {
  const debited = await tx.execute(
    `UPDATE wallets SET available_minor = available_minor - $1, version = version + 1
      WHERE id = $2 AND currency = $3 AND available_minor >= $1`,
    [amountMinor, walletId, currency]);
  if (debited.rowCount !== 1) throw new InsufficientFunds();

  await tx.execute(`INSERT INTO ledger_entries (...) VALUES (...), (...)`);
  await tx.execute(`INSERT INTO transactions (..., status) VALUES (..., 'PROCESSING')`);
  await tx.execute(`INSERT INTO outbox_events (...) VALUES (...)`);
});
// provider call happens here, after COMMIT
```

Spring: `@Transactional` — verify propagation, that the call is not self-invoked (proxy bypass), and that `RuntimeException` vs checked-exception rollback rules match your intent.

## Review checklist
- [ ] All writes that must be consistent are inside one transaction
- [ ] No HTTP/queue/email/sleep inside the transaction
- [ ] Transaction is short and has a statement timeout
- [ ] Lock ordering consistent; deadlock retry considered
- [ ] Every conditional update checks affected rows
- [ ] Events published after commit (outbox)
- [ ] Intermediate PROCESSING state is resolvable by a reconciler
- [ ] Rollback path verified with a test that forces a mid-transaction failure
- [ ] ORM transaction behaviour actually confirmed, not assumed
