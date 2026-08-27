# Ledger Design

## Purpose
Build the append-only accounting record that explains every unit of money in the system. If a fintech platform has one non-negotiable component, this is it.

## Principles
- **Double-entry or no entry.** Every movement debits one account and credits another; the sum of every transaction is zero.
- The ledger is **immutable**. Corrections are new, compensating entries — never edits.
- The ledger is the source of truth; balances are derived or reconciled against it.
- Every entry traces to a business event and to an external reference where one exists.

## Core model

```sql
CREATE TABLE ledger_accounts (
  id            UUID PRIMARY KEY,
  code          TEXT NOT NULL UNIQUE,          -- 'user_wallet', 'fee_income', 'gateway_clearing'
  type          TEXT NOT NULL,                 -- ASSET | LIABILITY | EQUITY | REVENUE | EXPENSE
  owner_type    TEXT,                          -- NULL for system accounts
  owner_id      UUID,
  currency      CHAR(3) NOT NULL,
  CONSTRAINT ck_type CHECK (type IN ('ASSET','LIABILITY','EQUITY','REVENUE','EXPENSE'))
);

CREATE TABLE ledger_entries (
  id              BIGSERIAL PRIMARY KEY,
  transaction_id  UUID        NOT NULL,        -- groups the entries of one event
  account_id      UUID        NOT NULL REFERENCES ledger_accounts(id),
  direction       TEXT        NOT NULL CHECK (direction IN ('DEBIT','CREDIT')),
  amount_minor    BIGINT      NOT NULL CHECK (amount_minor > 0),
  currency        CHAR(3)     NOT NULL,
  event_type      TEXT        NOT NULL,        -- PAYMENT_CAPTURED, PAYOUT_SETTLED, FEE_CHARGED...
  external_ref    TEXT,                        -- provider reference
  metadata        JSONB       NOT NULL DEFAULT '{}',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_entries_account_time ON ledger_entries (account_id, created_at DESC);
CREATE INDEX ix_entries_txn ON ledger_entries (transaction_id);
```
Amounts are always positive; `direction` carries the sign. This avoids an entire class of sign bugs.

## Rules

1. **Entries are written only in groups that balance**: `SUM(debits) = SUM(credits)` per `transaction_id`, per currency. Assert it in code and verify it with a job.
2. **Never `UPDATE` or `DELETE`** a ledger entry. Enforce with a trigger and with database permissions.
3. **Single currency per transaction group.** FX is two groups linked by a conversion transaction, each internally balanced, with the rate recorded. -> `money-handling.md`
4. **Every user-visible balance change has entries**; every entry has an event type that a human can understand.
5. **System accounts are explicit**: `gateway_clearing`, `bank_settlement`, `fee_income`, `tax_payable`, `cashback_expense`, `commission_payable`, `escrow`, `suspense`, `write_off`.
6. **Use `suspense` deliberately** for money you cannot yet classify (unmatched receipts). It must be monitored and drained — a growing suspense balance is an incident.
7. **Entries are written in the same DB transaction as the balance update.** Ledger and balance can never diverge by design; they only diverge through bugs, which the reconciler then catches.
8. **Idempotency**: a unique index on `(event_type, external_ref)` or on the business key prevents the same event being posted twice.
9. **Sign conventions by account type** are applied consistently when computing balances:
   - ASSET/EXPENSE: balance = debits − credits
   - LIABILITY/EQUITY/REVENUE: balance = credits − debits
10. **Retain forever.** Ledger data is not subject to routine deletion; PII linked to it is minimized rather than the entry removed. -> `pii-protection.md`

## Worked example — customer tops up 1,000.00 INR, fee 20.00

```
transaction_id = T1, currency INR
  DEBIT   gateway_clearing   100000    (asset increases: money arrived at the PSP)
  CREDIT  user_wallet:U1     100000    (liability increases: we owe the user)
transaction_id = T2  (fee)
  DEBIT   user_wallet:U1       2000    (liability decreases)
  CREDIT  fee_income           2000    (revenue increases)
```
The user's spendable balance = credits − debits on `user_wallet:U1` = 98,000 minor units. When the PSP settles to your bank:
```
transaction_id = T3
  DEBIT   bank_account       100000
  CREDIT  gateway_clearing   100000    (clearing account nets to zero)
```
A clearing account that does not trend to zero indicates unsettled or lost money.

## Derived balance and snapshots

```sql
-- authoritative balance
SELECT COALESCE(SUM(CASE WHEN direction='CREDIT' THEN amount_minor ELSE -amount_minor END), 0)
  FROM ledger_entries WHERE account_id = $1 AND currency = $2;
```
For scale, keep **periodic snapshots**: `(account_id, as_of, last_entry_id, balance_minor)`. Current balance = snapshot + entries after `last_entry_id`. Snapshots are a performance device, never a substitute for the entries.

## Verification jobs (run continuously)
- Trial balance: total debits = total credits, globally and per currency.
- Per-account: derived ledger balance == stored wallet balance.
- No orphan entries; no unbalanced transaction groups.
- Clearing and suspense accounts within expected bounds.
- Entry count and totals per day compared to provider reports. -> `reconciliation.md`

## Common mistakes
- Single-entry "transactions" table treated as a ledger — you can see movements but cannot prove the books balance.
- Editing an entry to fix a mistake, destroying the audit trail.
- Negative amounts used to represent debits, then a sign flipped somewhere and the trial balance still "passes".
- Mixing currencies in one transaction group.
- Crediting a user wallet with no counter-account (money from nowhere).
- Writing ledger entries asynchronously, so a crash leaves a balance change with no entries.
- No unique constraint, allowing a retried job to post the same entries twice.
- Deleting old entries for "performance" instead of snapshotting and archiving.
- Storing rounded display values in the ledger rather than exact amounts.

## Review checklist
- [ ] Every movement is double-entry and balances per transaction group
- [ ] Entries immutable, enforced at the DB level
- [ ] Single currency per group; FX recorded with rate and both legs
- [ ] System accounts defined, including clearing and suspense
- [ ] Entries and balance updates share one transaction
- [ ] Unique constraint prevents duplicate posting
- [ ] Balance derivation matches account-type sign conventions
- [ ] Snapshot strategy for scale, entries retained
- [ ] Trial balance and per-account verification jobs alert on divergence
