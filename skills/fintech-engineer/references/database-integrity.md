# Database Integrity

## Purpose
Make the database refuse to hold invalid financial state. Application bugs are inevitable; the schema is the last line of defence that does not get bypassed by a new endpoint, a job, or a manual script.

## Principles
- **Invariants belong in the schema.** If it must always be true, make it impossible to violate.
- Financial rows are facts, not editable documents.
- Every foreign key that matters is declared, indexed, and has an explicit delete behaviour.
- Nullable columns are a liability on money paths: `NULL` propagates silently through arithmetic and comparisons.

## Rules

1. **Money columns**: exact type, `NOT NULL`, with a `CHECK` where the domain requires it (`>= 0` for balances, `> 0` for transaction amounts).
2. **Currency `NOT NULL`** on every table that stores an amount; `CHECK (currency ~ '^[A-Z]{3}$')`.
3. **Every "only once" fact gets a unique index** — idempotency keys, provider event ids, `(user_id, currency)` wallets, `(merchant_id, cycle)` settlements.
4. **Foreign keys declared** with `ON DELETE RESTRICT` for financial parents. Never `CASCADE` a delete through money records.
5. **No `DELETE` on financial tables.** No soft-delete flag on ledger entries or transactions either — an accounting record that can disappear from a default query is worse than one that cannot be deleted at all.
6. **Ledger entries are append-only**, enforced by permissions and/or a trigger that rejects `UPDATE`/`DELETE`.
7. **Timestamps are `TIMESTAMPTZ`** (or UTC by convention, enforced), `NOT NULL`, DB-generated where possible.
8. **Enums are constrained** — native enum, lookup table with FK, or a `CHECK` list. Never a free-text status column.
9. **Every column read in a `WHERE`, `JOIN` or `ORDER BY` on a hot path is indexed**, including the FK columns most ORMs do not index automatically.
10. **Monetary aggregates are not stored without a way to re-derive them.** A cached balance must be reconcilable against the ledger.

## Constraint patterns worth copying

```sql
-- balance can never go negative, whatever the code does
ALTER TABLE wallets ADD CONSTRAINT ck_wallet_non_negative
  CHECK (available_minor >= 0 AND held_minor >= 0);

-- exactly one wallet per user per currency
CREATE UNIQUE INDEX uq_wallet_user_currency ON wallets (user_id, currency);

-- provider events processed once
CREATE UNIQUE INDEX uq_provider_event ON webhook_events (provider, event_id);

-- refunds can never exceed the payment (enforced by the guarded update + this check)
ALTER TABLE payments ADD CONSTRAINT ck_refund_bound
  CHECK (refunded_minor >= 0 AND refunded_minor <= amount_minor);

-- only one active payout per idempotency key
CREATE UNIQUE INDEX uq_payout_idem ON payouts (actor_id, idempotency_key);

-- partial unique: only one PENDING KYC submission per user
CREATE UNIQUE INDEX uq_kyc_pending ON kyc_submissions (user_id) WHERE status = 'PENDING';

-- double-entry must balance per transaction (deferred check or verified by job)
-- SUM(CASE WHEN direction='DEBIT' THEN amount ELSE -amount END) = 0 per transaction_id
```

Append-only enforcement:
```sql
CREATE OR REPLACE FUNCTION reject_mutation() RETURNS trigger AS $$
BEGIN RAISE EXCEPTION 'ledger_entries is append-only'; END; $$ LANGUAGE plpgsql;
CREATE TRIGGER trg_ledger_immutable BEFORE UPDATE OR DELETE ON ledger_entries
  FOR EACH ROW EXECUTE FUNCTION reject_mutation();
```

## MongoDB / document stores
The same invariants still apply; you must implement them differently:
- Unique indexes work — use them for idempotency and event ids.
- Use `$inc` with a filter (`{ balance: { $gte: amount } }`) for atomic conditional decrement; check `modifiedCount`.
- Multi-document atomicity requires transactions on a replica set; otherwise design so each atomic unit is one document.
- Use JSON Schema validators for required fields and types.
- Store money as `Decimal128` or integer minor units, never as `Double`.
- Embedding a ledger array inside a wallet document caps growth and creates contention — prefer a separate collection.

## Integrity checks that run continuously
Ship these as jobs, not as one-off scripts:
- Sum of ledger entries per account == stored balance (per currency).
- Every transaction has balanced debits and credits.
- No orphan ledger entries (transaction missing) and no transaction without entries.
- No transaction stuck in `PENDING`/`PROCESSING` beyond its SLA.
- No negative balances anywhere.
- Provider record count and total per day == internal count and total.

Alert on any non-zero result. -> `reconciliation.md`, `monitoring.md`

## Common mistakes
- FK columns without indexes, turning a join or a cascade check into a table scan under load.
- `ON DELETE CASCADE` from users to wallets to ledger entries — one deletion erases the audit trail.
- Storing status as `VARCHAR` with five spellings in production ('success', 'SUCCESS', 'succeeded'...).
- Adding a `NOT NULL` column with a default on a large hot table without considering lock behaviour. -> `database-migrations.md`
- Relying on ORM-level validation while jobs and raw SQL bypass it.
- Using `float`/`double` in the schema and fixing it "in the application layer".
- Unique constraint declared in the ORM model only, never created in the database.
- No constraint preventing two wallets for the same user, discovered only when balances split.

## Review checklist
- [ ] Money columns exact, `NOT NULL`, checked
- [ ] Currency stored and validated
- [ ] Unique indexes for every once-only fact
- [ ] FKs declared, indexed, `RESTRICT` on financial parents
- [ ] No delete path on transactions or ledger entries
- [ ] Ledger immutability enforced at the DB level
- [ ] Status values constrained
- [ ] Timestamps timezone-safe and DB-generated
- [ ] Integrity jobs exist and alert
- [ ] Constraints verified in the actual database, not just in the ORM model
