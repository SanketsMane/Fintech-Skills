# Wallet Systems

## Purpose
Design stored-value accounts that hold customer money correctly, with balances that can always be explained.

## Principles
- A wallet balance is a **liability** you owe the customer. It must always be explainable from a ledger.
- One wallet = one owner + one currency + one purpose. Multi-currency means multiple wallets.
- Money is never created or destroyed inside your system; it moves between accounts. Every credit has a matching source account.
- Available balance is what the user may spend *now*; it is not the total.

## The balance model

Track at least:

| Field | Meaning |
| --- | --- |
| `available_minor` | Spendable now |
| `held_minor` | Reserved for in-flight operations (payouts, authorizations) |
| `pending_credit_minor` | Incoming, not yet usable (unsettled deposit) |
| `ledger_minor` (derived) | `available + held` — the accounting balance |

Show and name each one in the UI. -> `../../fintech-platform-uiux/references/wallet-ui.md`

## Rules

1. **Every balance change writes ledger entries in the same transaction.** No exceptions — not for admin adjustments, not for corrections, not for migrations. -> `ledger-design.md`
2. **The stored balance is a cache of the ledger**, reconciled continuously. If they diverge, the ledger wins and an alert fires. -> `balance-integrity.md`
3. **Debits use an atomic guarded update** with `CHECK (available_minor >= 0)` at the database level.
4. **Holds, not optimistic debits**, for operations with a delayed outcome: move `available → held`, then on success `held → out`, on failure `held → available`.
5. **One wallet per (user, currency)** enforced by a unique index; created idempotently.
6. **Wallet state machine**: `ACTIVE`, `FROZEN` (no debits), `SUSPENDED` (no debits or credits), `CLOSED` (zero balance required). Enforce on every operation.
7. **Credits are as dangerous as debits.** A wallet credit is money created from your platform's perspective; it must always have a funding source account and an authorization path.
8. **Internal system accounts exist and are explicit**: fee income, cashback expense, gateway float/clearing, escrow, suspense, write-off. Money entering a user wallet comes *from* one of them.
9. **Never `UPDATE wallet SET balance = :computed`.** Always relative (`balance + :delta`) with a guard, so concurrent operations compose.
10. **Zero and negative**: decide explicitly whether negative balances are permitted (usually not; if overdraft exists, it is a credit product with its own rules) and enforce it in the schema.

## Schema sketch

```sql
CREATE TABLE wallets (
  id                   UUID PRIMARY KEY,
  owner_type           TEXT NOT NULL,          -- USER | MERCHANT | SYSTEM
  owner_id             UUID NOT NULL,
  currency             CHAR(3) NOT NULL,
  purpose              TEXT NOT NULL DEFAULT 'PRIMARY',
  available_minor      BIGINT NOT NULL DEFAULT 0,
  held_minor           BIGINT NOT NULL DEFAULT 0,
  status               TEXT NOT NULL DEFAULT 'ACTIVE',
  version              BIGINT NOT NULL DEFAULT 0,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT ck_non_negative CHECK (available_minor >= 0 AND held_minor >= 0),
  CONSTRAINT ck_status CHECK (status IN ('ACTIVE','FROZEN','SUSPENDED','CLOSED'))
);
CREATE UNIQUE INDEX uq_wallet_owner ON wallets (owner_type, owner_id, currency, purpose);
```

## Core operations

```sql
-- DEBIT (spend): atomic, guarded, status-aware
UPDATE wallets
   SET available_minor = available_minor - $1, version = version + 1, updated_at = now()
 WHERE id = $2 AND currency = $3 AND status = 'ACTIVE' AND available_minor >= $1;
-- rowCount = 0 -> insufficient funds OR wallet not active. Distinguish before responding.

-- HOLD (reserve for an in-flight payout)
UPDATE wallets
   SET available_minor = available_minor - $1, held_minor = held_minor + $1, version = version + 1
 WHERE id = $2 AND status = 'ACTIVE' AND available_minor >= $1;

-- RELEASE (operation failed)
UPDATE wallets SET held_minor = held_minor - $1, available_minor = available_minor + $1, version = version + 1
 WHERE id = $2 AND held_minor >= $1;

-- CAPTURE (operation succeeded; money leaves the platform)
UPDATE wallets SET held_minor = held_minor - $1, version = version + 1
 WHERE id = $2 AND held_minor >= $1;

-- CREDIT
UPDATE wallets SET available_minor = available_minor + $1, version = version + 1
 WHERE id = $2 AND status IN ('ACTIVE','FROZEN');
```
Every one of these is accompanied by ledger entries in the same transaction, and every one checks `rowCount`.

## Operation table

| Operation | Wallet effect | Ledger (double entry) |
| --- | --- | --- |
| Deposit settled | `available +A` | DR gateway_clearing / CR user_wallet |
| Payment to merchant | `available -A` | DR user_wallet / CR merchant_wallet |
| Payout initiated | `available -A`, `held +A` | DR user_wallet / CR payout_clearing |
| Payout succeeded | `held -A` | DR payout_clearing / CR bank_settlement |
| Payout failed | `held -A`, `available +A` | DR payout_clearing / CR user_wallet |
| Fee charged | `available -F` | DR user_wallet / CR fee_income |
| Cashback granted | `available +C` | DR cashback_expense / CR user_wallet |
| Cashback clawback | `available -C` | DR user_wallet / CR cashback_expense |
| Refund received | `available +A` | DR merchant_wallet / CR user_wallet |

## Common mistakes
- A single `balance` column with no holds, so in-flight payouts are spendable twice.
- Crediting a wallet with no counter-account — money appearing from nowhere, unreconcilable.
- Updating the balance without ledger entries "just this once" for an admin fix.
- `SET balance = :newValue` computed in application code.
- Allowing debits on a frozen wallet because the status check lives only in the controller.
- Two wallets for the same user+currency due to a missing unique index.
- Storing balance in Redis for speed and treating it as authoritative.
- Closing a wallet with a non-zero balance and losing the liability.
- Summing balances across currencies for a "total balance" display.

## Review checklist
- [ ] One wallet per owner+currency+purpose, uniquely constrained
- [ ] available/held/pending modelled separately
- [ ] Every mutation atomic, guarded, status-aware, rowCount-checked
- [ ] Ledger entries written in the same transaction, always
- [ ] Every credit has an explicit funding system account
- [ ] Non-negative enforced by a DB constraint
- [ ] Wallet status enforced at the data layer
- [ ] Holds used for delayed-outcome operations, released on failure
- [ ] Balance reconciled against the ledger continuously with alerting
