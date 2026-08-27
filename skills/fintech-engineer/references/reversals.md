# Reversals, Chargebacks and Disputes

## Purpose
Undo or contest money movement that should not have stood — internal errors, provider reversals, and customer-initiated disputes — without ever mutating the original record.

## Distinctions that matter

| Term | Meaning | Initiated by |
| --- | --- | --- |
| **Reversal** | Undo an internal movement (wrong credit, failed downstream step) | Your system |
| **Refund** | Return a captured payment to the payer | Merchant/platform. -> `refunds.md` |
| **Void / cancel** | Cancel before capture/settlement | Either, only while not final |
| **Chargeback** | Forced reversal via the card network / bank | Cardholder's issuer |
| **Dispute** | The process around a chargeback claim | Cardholder |
| **Adjustment** | Correcting entry for an accounting discrepancy | Finance/ops, audited |

## Rules

1. **Reversals are compensating transactions.** Original stays; a linked reversal is created. Never delete, never edit.
2. **Reversal must be idempotent** — unique key on `(original_transaction_id, reason_code)` or an explicit reversal key. A double reversal is a double credit.
3. **A reversal cannot exceed the original**, and an already-reversed amount cannot be reversed again. Enforce atomically.
4. **Reversal of a reversal is not allowed.** If the reversal was wrong, issue a new corrective transaction with its own reason.
5. **Chargebacks are events from the network with their own lifecycle**: `RECEIVED → EVIDENCE_REQUIRED → UNDER_REVIEW → WON | LOST`, plus possible pre-arbitration. Model them; do not squeeze them into the refund table.
6. **On chargeback receipt, debit the merchant immediately** (per your merchant agreement) into a dispute-hold account, and hold the funds pending the outcome. Funds released or lost at resolution.
7. **Capture evidence at transaction time**, not at dispute time: IP, device, 3DS/authentication result, delivery/service proof, timestamps, and the customer's acknowledgement. Retrieval later is usually impossible.
8. **Chargeback fees** are real and separate from the disputed amount; record both.
9. **Alert and track the dispute ratio** per merchant — networks impose thresholds, and exceeding them has commercial consequences.
10. **Never auto-reverse based on a customer claim.** Reversals are triggered by verified events or authorized operators, with an audit trail.

## Ledger treatment

```
Internal reversal (wrongly credited 500):
  DR user_wallet:U1        50000
  CR reversal_clearing     50000      reason: DUPLICATE_CREDIT, links to original T-id

Chargeback received (1,000 disputed + 250 fee):
  DR merchant_wallet:M1   100000
  CR dispute_hold         100000
  DR merchant_wallet:M1    25000
  CR fee_income            25000      (chargeback fee)

Dispute won:
  DR dispute_hold         100000
  CR merchant_wallet:M1   100000      (fee usually not returned - verify with the provider)

Dispute lost:
  DR dispute_hold         100000
  CR gateway_clearing     100000      (money leaves to the issuer)
```

## Model sketch
```sql
CREATE TABLE reversals (
  id                     UUID PRIMARY KEY,
  original_transaction_id UUID NOT NULL,
  amount_minor           BIGINT NOT NULL CHECK (amount_minor > 0),
  currency               CHAR(3) NOT NULL,
  reason_code            TEXT NOT NULL,
  initiated_by           TEXT NOT NULL,     -- SYSTEM | OPERATOR | PROVIDER
  actor_id               UUID,
  approved_by            UUID,
  status                 TEXT NOT NULL,
  created_at             TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX uq_reversal ON reversals (original_transaction_id, reason_code, coalesce(actor_id,'00000000-0000-0000-0000-000000000000'::uuid));
```

## When the balance is already spent
The common hard case: you credited a user in error, they spent it, now you must reverse.
- Never force the balance negative unless the product explicitly supports a debit balance.
- Model a **recovery receivable**: the user's wallet goes to zero, the remainder becomes an obligation tracked in a receivable account, recovered from future credits.
- The rule for who bears the loss is a business decision — **ask**. Implement whichever is chosen with explicit ledger entries.

## Common mistakes
- Reversing by subtracting from the balance without ledger entries.
- Reversal endpoint without idempotency — a retry double-credits.
- Chargebacks handled as refunds, so dispute state and fees are invisible.
- No evidence captured at transaction time, so every dispute is lost by default.
- Automatically reversing on a customer support request with no approval trail.
- Allowing a reversal of a reversal, creating an oscillating pair nobody can read.
- Forcing a wallet negative and breaking every downstream assumption.
- Not adjusting settlement after a post-settlement chargeback.

## Review checklist
- [ ] Reversal is a linked compensating record; original untouched
- [ ] Idempotent and bounded by the original amount
- [ ] Reversal-of-reversal prevented
- [ ] Chargeback lifecycle modelled with its own states and fees
- [ ] Funds held on dispute receipt; released or lost at resolution
- [ ] Evidence captured at transaction time
- [ ] Dispute ratios tracked and alerted
- [ ] Insufficient-balance recovery path defined and implemented
- [ ] Every reversal has actor, reason and approval recorded
