# Race Conditions

## Purpose
A catalogue of the races that actually occur in payment and wallet systems, each with its failure sequence and its fix. Use this as a checklist when reviewing or designing any money path.

## How to hunt one
For each money operation, write the steps as a timeline and interleave two copies of it. If any interleaving produces a wrong result, you have found a race. Pay attention to every gap between a **read** and the **write** that depends on it.

---

## 1. Double spend (check-then-debit)
**Sequence**
```
T1 read balance = 100        T2 read balance = 100
T1 check 100 >= 100 ✓        T2 check 100 >= 100 ✓
T1 write balance = 0         T2 write balance = 0
Result: 200 withdrawn from a 100 balance.
```
**Fix** Atomic conditional update `WHERE available_minor >= :amount`, or `SELECT ... FOR UPDATE`, plus a DB `CHECK (available_minor >= 0)`.

## 2. Duplicate submit / double click
Two identical requests from the same user milliseconds apart.
**Fix** Idempotency key with a unique constraint (`idempotency.md`). UI disabling the button is not a fix.

## 3. Webhook + polling collision
The provider webhook and your status-poll job both mark the same transaction succeeded and both credit the wallet.
**Fix** Guarded transition `UPDATE ... WHERE status = 'PROCESSING'` and credit only when `rowCount = 1`. Unique index on `(provider, provider_ref, effect)`.

## 4. Duplicate webhook delivery
Providers retry; the same event arrives twice.
**Fix** Unique constraint on the provider event id, plus an idempotent effect.

## 5. Out-of-order webhooks
`succeeded` arrives before `processing`, or a stale `pending` arrives after `succeeded`.
**Fix** Never regress a terminal state. Compare provider event timestamps/sequence and ignore older ones. Explicitly allowed transitions only.

## 6. Limit bypass under parallelism
Daily limit 50,000. Ten parallel requests of 10,000 each read `spent = 0`.
**Fix** Atomic counter update with the check in the `WHERE`:
```sql
UPDATE daily_limits SET spent_minor = spent_minor + $1
 WHERE user_id = $2 AND day = $3 AND spent_minor + $1 <= limit_minor;
```
Insert the row for the day with `ON CONFLICT DO NOTHING` first.

## 7. Coupon / promo over-redemption
`SELECT count(*) < max_redemptions` then `INSERT`.
**Fix** A counter column updated conditionally, or a unique index on `(coupon_id, user_id)` plus a bounded counter.

## 8. Duplicate wallet / account creation
Two concurrent first-time requests each create a wallet for the same user; balances then split across two rows.
**Fix** `UNIQUE (user_id, currency)` and `INSERT ... ON CONFLICT DO NOTHING RETURNING`, then re-select.

## 9. Sequence collision
`MAX(invoice_no)+1` under parallelism produces duplicates, or a unique-violation storm.
**Fix** DB sequence, or a dedicated counter row with `UPDATE ... RETURNING`. For gapless legal sequences, a single-row counter locked in the same transaction.

## 10. Transfer deadlock
A→B and B→A concurrently lock in opposite order.
**Fix** Sort account ids and lock in a fixed order. Add bounded deadlock retry.

## 11. Refund exceeding the original
Two partial refunds of 60 each against a 100 payment, both reading `refunded_total = 0`.
**Fix** Atomic guarded update on the payment row: `SET refunded_minor = refunded_minor + $1 WHERE id = $2 AND refunded_minor + $1 <= amount_minor`.

## 12. Cron overlap
The 00:00 settlement run is still going when the 00:05 run starts; both process the same batch.
**Fix** A DB-backed job claim (`UPDATE job_runs SET status='RUNNING' WHERE name=$1 AND status='IDLE'`) or `SELECT ... FOR UPDATE SKIP LOCKED` on work items. Make the job idempotent regardless.

## 13. Queue redelivery during processing
Visibility timeout expires while the consumer is still working; a second consumer starts the same message.
**Fix** Idempotent consumers, a processing claim row, and a visibility timeout longer than p99 processing time.

## 14. Stale cache authorizing a spend
Balance or limit read from cache while a concurrent debit already consumed it.
**Fix** Never authorize money movement from cache. Read authoritative values in the same transaction. -> `caching.md`

## 15. TOCTOU on status
Read `status = 'PENDING'`, do work, write `status = 'CANCELLED'` while the payment already succeeded.
**Fix** Guarded update on the expected status; handle `rowCount = 0` as "state changed under me".

## 16. Balance snapshot vs ledger append
A statement job reads the balance and the ledger separately while a transaction commits in between; the statement does not balance.
**Fix** Read both in one transaction/snapshot, or derive the balance from the ledger as of a sequence number.

## 17. KYC/limit upgrade mid-flight
Limits change while a transaction is in flight; the check used the old tier, the debit uses the new.
**Fix** Capture the limit values used in the transaction record, and evaluate limits once, atomically.

## 18. Idempotency-record race
Check-then-insert on the idempotency table itself.
**Fix** Insert first and handle the unique violation.

---

## Rules
1. Any gap between reading a financial value and writing based on it is a bug until proven otherwise.
2. Never trust "this cannot happen twice" — clients retry, load balancers retry, users double click, providers redeliver.
3. Enforce every invariant in the database; application checks are advisory.
4. Every guarded update must inspect its affected row count.
5. Every CRITICAL change gets a parallel-execution test against a real database.

## Common mistakes
- Testing races with mocks (proves nothing) or with `Promise.all` against a single in-memory fake.
- Adding a `try/catch` around a unique-violation and swallowing it without deciding what the duplicate means.
- Believing an application-level mutex protects a horizontally scaled deployment.
- Fixing the race in one entry point while an admin endpoint, a job and a script take the same unguarded path.

## Review checklist
- [ ] Every read-then-write on money identified and made atomic
- [ ] Guarded transitions everywhere status changes
- [ ] Unique constraints for every "only once" business fact
- [ ] Limits and counters updated conditionally, never via SUM-then-insert
- [ ] Lock ordering fixed; deadlock retries bounded
- [ ] Jobs and consumers safe under overlap and redelivery
- [ ] No money decision made from cached data
- [ ] Parallel test proving exactly-once effect
