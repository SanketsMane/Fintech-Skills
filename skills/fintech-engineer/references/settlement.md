# Settlement

## Purpose
Move net funds to merchants, partners or bank accounts on a defined cycle, correctly and provably, and represent the state of that money at every step.

## Principles
- Settlement is a **batch financial event**, not a bulk loop over payouts. It has its own record, its own state, and its own reconciliation.
- The settlement amount is derived from the ledger, not recomputed ad hoc.
- Deterministic and repeatable: running the same cycle twice must produce one settlement, and re-running the calculation must give the same number.

## Model

```sql
CREATE TABLE settlements (
  id                UUID PRIMARY KEY,
  merchant_id       UUID NOT NULL,
  cycle_start       DATE NOT NULL,
  cycle_end         DATE NOT NULL,
  currency          CHAR(3) NOT NULL,
  gross_minor       BIGINT NOT NULL,      -- captured payments in the window
  refunds_minor     BIGINT NOT NULL,
  chargebacks_minor BIGINT NOT NULL,
  fees_minor        BIGINT NOT NULL,
  tax_minor         BIGINT NOT NULL,
  adjustments_minor BIGINT NOT NULL,      -- prior-cycle corrections, reserves released
  reserve_minor     BIGINT NOT NULL,      -- rolling reserve withheld
  net_minor         BIGINT NOT NULL,
  status            TEXT NOT NULL,        -- CALCULATED|APPROVED|PROCESSING|PAID|FAILED|ON_HOLD
  provider_ref      TEXT,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX uq_settlement_cycle ON settlements (merchant_id, cycle_start, cycle_end, currency);
```
The unique index is the idempotency guarantee for the whole cycle.

## Rules

1. **The cycle window is closed and explicit** (`[start, end)` on a defined timezone). Late-arriving transactions belong to the next cycle, never retroactively to a settled one.
2. **`net = gross − refunds − chargebacks − fees − tax − reserve + adjustments`**, computed in one place, from ledger data, with every component stored.
3. **Never mutate a settled settlement.** Corrections appear as adjustments in the next cycle, linked to the original.
4. **Settlement state machine** is guarded like any other money state machine, with `PAID` terminal.
5. **Funds move via a payout with holds**: the settlement debits the merchant's payable balance into a clearing account when it enters `PROCESSING`, and clears on confirmation.
6. **Negative net is a real case** (refunds exceed sales): do not pay out; carry forward as a debit balance, and define recovery explicitly. This must be handled, not crashed on.
7. **Rounding at the settlement level only**, once, with the remainder assigned to a named account.
8. **Reconcile every settlement** against the provider's/bank's actual transfer, by amount and reference. -> `reconciliation.md`
9. **A merchant on hold, unverified, or with a failed KYC does not settle** — the funds stay in a payable/escrow state with a visible reason.
10. **Statements are generated from the stored components**, so what the merchant sees always matches what was paid.

## The cycle job

```
1. Claim the cycle (idempotent): INSERT settlements(...) ON CONFLICT DO NOTHING.
   If not inserted -> already calculated. Exit.
2. Sum ledger entries in [cycle_start, cycle_end) by component, per merchant, per currency.
3. Apply reserve policy and prior-cycle adjustments.
4. Compute net. Persist all components. status = CALCULATED.
5. Approve (automatic under threshold; maker-checker above).
6. Initiate payout with settlement id as the idempotency key. status = PROCESSING, funds held.
7. On confirmation: status = PAID, ledger entries posted, statement generated, merchant notified.
8. On failure: status = FAILED, hold released, alert raised. Never silently retry.
9. Reconcile against the bank/provider report the next day.
```

Each step is idempotent, so a job restart mid-cycle is safe.

## Rolling reserves and holds
If the product withholds a percentage as a reserve, model it as a real balance in a `reserve` account with a scheduled release date — not as a number subtracted in a report. Released reserves appear as adjustments in a later cycle.

## Common mistakes
- Recomputing settlement totals from the transaction table with a slightly different filter than the ledger uses, producing two truths.
- No unique constraint on the cycle, so a job retry settles twice.
- Timezone ambiguity at the cycle boundary, moving transactions between cycles on re-run.
- Editing a `PAID` settlement to correct an error.
- Crashing or paying a negative net.
- Fees calculated per transaction and rounded per transaction, then summed — differing from the merchant's expectation of a single rounding.
- Paying out before the underlying payments have actually settled from the PSP, creating platform exposure.
- Statement generated from a live query, so it changes after refunds are processed.

## Review checklist
- [ ] Cycle window explicit with a defined timezone; boundaries tested
- [ ] Unique constraint per merchant/cycle/currency
- [ ] Net computed from the ledger with all components stored
- [ ] State machine guarded; PAID immutable
- [ ] Funds held during PROCESSING; released on failure
- [ ] Negative net handled and carried forward
- [ ] Rounding once, remainder accounted
- [ ] Hold/KYC/risk gates prevent settlement with a visible reason
- [ ] Reconciliation against bank/provider records
- [ ] Statements generated from stored components
