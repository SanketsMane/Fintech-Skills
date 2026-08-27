# Refunds

## Purpose
Return captured money to the payer safely: correct amount, correct destination, exactly once, with the downstream effects (fees, cashback, commission, settlement) handled.

## Principles
- A refund is a **new transaction linked to the original**, never an edit of it.
- Refunds are constrained by the original: same instrument, same currency, bounded by the remaining refundable amount.
- The money path back is not symmetric with the money path in — fees may not be returned, timing differs, and some rails cannot refund at all.

## Rules

1. **Never mutate the original payment's status to `REFUNDED`** as the record of the refund. Create a `refunds` row; optionally maintain a `refunded_minor` aggregate on the payment for fast checks.
2. **Refund to the original instrument only.** Refunding to a different destination is a fraud vector and generally a compliance issue. -> `fraud-and-abuse.md`
3. **Bound atomically**: `refunded_minor + amount <= amount_minor`, enforced by a guarded update and a `CHECK` constraint. -> `race-conditions.md`
4. **Idempotent by design**: unique key on `(payment_id, idempotency_key)`; pass the key to the provider.
5. **Support partial and multiple refunds**, summing to no more than the original.
6. **Decide fee treatment explicitly** — is the platform fee returned on refund? This is a business rule; **ask, do not assume**. Whatever it is, it must be recorded in the ledger.
7. **Cascade the consequences**: reverse cashback granted on the refunded amount, reverse commission accrued, adjust the merchant's settlement, and update limits/velocity counters where relevant.
8. **Time limits** enforced server-side (provider windows are real: cards typically 180 days, UPI shorter, and some rails not at all).
9. **State machine**: `REQUESTED → PROCESSING → SUCCEEDED | FAILED`. Provider confirmation is required before the refund is shown as complete.
10. **Failed refunds must be visible and actionable**, never silently dropped — the customer is waiting for money.
11. **Authorization**: who may refund, up to what amount, and with what approval. Support agents need limits and maker-checker above a threshold.

## Model

```sql
CREATE TABLE refunds (
  id               UUID PRIMARY KEY,
  payment_id       UUID NOT NULL REFERENCES payments(id),
  amount_minor     BIGINT NOT NULL CHECK (amount_minor > 0),
  currency         CHAR(3) NOT NULL,
  reason_code      TEXT NOT NULL,
  status           TEXT NOT NULL,
  idempotency_key  TEXT NOT NULL,
  requested_by     UUID NOT NULL,
  approved_by      UUID,
  provider_ref     TEXT,
  failure_code     TEXT,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX uq_refund_idem ON refunds (payment_id, idempotency_key);
ALTER TABLE payments ADD CONSTRAINT ck_refund_bound
  CHECK (refunded_minor >= 0 AND refunded_minor <= amount_minor);
```

## Safe issue flow

```sql
BEGIN;
  -- 1. atomically reserve the refundable amount
  UPDATE payments SET refunded_minor = refunded_minor + $amount
   WHERE id = $paymentId AND status = 'SUCCEEDED'
     AND refunded_minor + $amount <= amount_minor;
  -- rowCount = 0 -> already fully refunded, not refundable, or concurrent refund won
  -- 2. create the refund row (unique on idempotency key)
  INSERT INTO refunds (...) VALUES (..., 'PROCESSING');
  -- 3. ledger: DR merchant_wallet / CR refund_clearing
COMMIT;

-- 4. call the provider OUTSIDE the transaction, with our refund id as the idempotency key
-- 5. on confirmation: guarded transition to SUCCEEDED, ledger DR refund_clearing / CR customer
-- 6. on definite failure: guarded transition to FAILED, release the reservation
--    (UPDATE payments SET refunded_minor = refunded_minor - $amount WHERE ...),
--    reverse the clearing entries, notify.
-- 7. on timeout/unknown: leave PROCESSING and let reconciliation resolve it. Never guess.
```

## Cascading effects checklist
When a refund succeeds, decide and implement each:
- Cashback granted on this payment → clawback (proportional for partial refunds). -> `cashback.md`
- Commission accrued to a partner → reverse. -> `commissions.md`
- Platform fee → returned or retained (business rule), ledger entries either way.
- Tax collected → adjusted per the applicable rule; **verify, do not invent**.
- Merchant settlement → reduce the current cycle or create an adjustment. -> `settlement.md`
- Loyalty points / limits / velocity counters → adjusted.
- Statements and receipts → the refund appears as its own line, the original remains.

## Common mistakes
- `payment.status = 'REFUNDED'` with no separate record, losing partial-refund history.
- Two concurrent partial refunds each passing a stale `refunded_minor` check.
- Refunding to a "current" payment method rather than the original instrument.
- Not reversing cashback, letting a buy-refund loop drain the incentive budget.
- Treating a provider timeout as a failed refund and releasing the reservation, then the provider actually refunds — the customer gets the money twice.
- Refund amount taken from client input without bounding against the original.
- No visibility for failed refunds; discovered via a support complaint weeks later.
- Refunding after settlement without adjusting the merchant's payable balance, leaving the platform out of pocket.

## Review checklist
- [ ] Refund is a separate linked record; original preserved
- [ ] Amount atomically bounded by the original; DB constraint present
- [ ] Idempotency key unique per payment and passed to the provider
- [ ] Original instrument enforced
- [ ] Fee/tax/cashback/commission consequences defined and implemented
- [ ] Settlement impact handled
- [ ] Provider confirmation required before showing success
- [ ] Unknown outcomes go to reconciliation, never guessed
- [ ] Failed refunds surfaced and actionable
- [ ] Authorization limits and approvals enforced
