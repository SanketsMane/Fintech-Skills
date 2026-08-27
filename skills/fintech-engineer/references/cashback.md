# Cashback and Incentives

## Purpose
Grant rewards without creating money leaks, double credits, farming loopholes or unrecoverable payouts.

## Principles
- **Cashback is real money leaving the business.** It gets the same rigor as a payout, not the rigor of a marketing banner.
- Every incentive will be farmed. Model the abuse case before launch. -> `fraud-and-abuse.md`
- Grant on a **terminal, settled** event — never on initiation.
- Every grant must be reversible.

## Rules

1. **Trigger on settlement, not on initiation.** A payment that later fails, times out or is refunded must never have produced a credit.
2. **Idempotent grant**: unique on `(campaign_id, user_id, source_transaction_id)`. A retried job or duplicate webhook cannot double-credit.
3. **Budget enforcement is atomic**: campaign budget is a counter decremented in the same transaction as the grant, with a guard, so a campaign cannot overspend under concurrency.
4. **Per-user and per-period caps** enforced atomically the same way (per day, per month, per campaign, lifetime).
5. **Eligibility evaluated server-side at grant time**, against the state at the qualifying event: KYC tier, account status, first-transaction flag, device/instrument uniqueness.
6. **Clawback path exists from day one**: refund, chargeback, fraud finding, or campaign error must be able to reverse the credit — proportionally for partial refunds. -> `reversals.md`
7. **Holding period before spendability** for high-abuse products: credit as `pending_credit`, convert to `available` after the refund/chargeback window.
8. **Ledger entries always**: `DR cashback_expense / CR user_wallet`. Cashback that appears in a balance without an expense entry is unaccounted money.
9. **Campaign rules are versioned and effective-dated**; the version used is stored on every grant.
10. **Never expose the rules or remaining budget** in API responses or error messages — that is a farming map.

## Model

```sql
CREATE TABLE cashback_grants (
  id                    UUID PRIMARY KEY,
  campaign_id           UUID NOT NULL,
  campaign_version      INT  NOT NULL,
  user_id               UUID NOT NULL,
  source_transaction_id UUID NOT NULL,
  amount_minor          BIGINT NOT NULL CHECK (amount_minor > 0),
  currency              CHAR(3) NOT NULL,
  status                TEXT NOT NULL,          -- PENDING | CREDITED | REVERSED | EXPIRED
  eligible_at           TIMESTAMPTZ,            -- end of the holding period
  reversed_minor        BIGINT NOT NULL DEFAULT 0,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT ck_reversal_bound CHECK (reversed_minor >= 0 AND reversed_minor <= amount_minor)
);
CREATE UNIQUE INDEX uq_cashback_once ON cashback_grants (campaign_id, user_id, source_transaction_id);
```

Atomic budget consumption:
```sql
UPDATE campaigns
   SET spent_minor = spent_minor + $amount
 WHERE id = $campaignId
   AND status = 'ACTIVE'
   AND now() BETWEEN starts_at AND ends_at
   AND spent_minor + $amount <= budget_minor;
-- rowCount = 0 -> budget exhausted, campaign inactive, or outside the window. No grant.
```
Both statements run in the same transaction as the ledger entries and the wallet credit.

## Anti-farming controls
- Deduplicate by **device id + instrument fingerprint + verified identity**, not by account or email.
- Require a qualifying transaction that itself cannot be trivially reversed for free.
- Delay the credit (holding period) past the refund window.
- Cap per user, per device, per instrument, per period.
- Detect rings: many accounts sharing a device, an IP, a beneficiary or an instrument.
- Referral rewards require the referee to complete a real qualifying action, and both legs are clawback-able.

## Proportional clawback
```ts
// original payment 1000, cashback 50 (5%). Partial refund of 400.
const clawbackMinor = (grant.amountMinor * refundedMinor) / originalMinor;   // exact integer math, round once
```
Apply through a guarded update bounded by `reversed_minor <= amount_minor`, with ledger entries, and handle the case where the user has already spent the balance. -> `reversals.md`

## Common mistakes
- Crediting at payment initiation; the payment fails and the cashback stays.
- No unique constraint, so a webhook retry grants twice.
- Budget checked with `SELECT` then `UPDATE`, overspending under concurrency.
- Cashback credited directly to the balance with no ledger entry.
- No clawback design, making refund abuse free money.
- Deduplicating by email or phone only.
- Campaign rules changed in place, so historical grants can no longer be explained.
- Returning "you are not eligible because you already claimed on this device" — teaching the attacker the rule.
- Instant spendable cashback on a card product with a 120-day chargeback window.

## Review checklist
- [ ] Granted only on terminal, settled events
- [ ] Unique constraint prevents duplicate grants
- [ ] Budget and caps enforced atomically in the same transaction
- [ ] Eligibility evaluated server-side at grant time
- [ ] Ledger entries with a real expense account
- [ ] Clawback implemented, proportional, bounded, with a spent-balance path
- [ ] Holding period appropriate to the refund/chargeback window
- [ ] Anti-farming keyed on device/instrument/identity
- [ ] Campaign rules versioned; version stored per grant
- [ ] No rule or budget disclosure in API responses
