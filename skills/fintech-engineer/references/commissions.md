# Commissions, Fees and Taxes

## Purpose
Calculate, accrue and pay revenue shares, platform fees and taxes so that the numbers are reproducible, auditable and consistent between what the user sees, what the ledger records and what is paid.

## Principles
- Fee and commission rules are **business rules you must obtain, not derive**. Ask; never invent a percentage, a slab or a tax rate.
- Rules change over time. Every calculated amount must record the rule version used, so historical records stay explainable.
- Accrual and payment are different events with different timing and different ledger entries.

## Rules

1. **Store the rule that produced each amount**: rule id/version, rate, base, tier, and the rounding mode. Never recompute a historical fee from current configuration.
2. **Define the base explicitly**: is commission on gross, on net-of-refunds, on net-of-fees, inclusive or exclusive of tax? Ambiguity here is the single largest source of partner disputes.
3. **One calculation module** used by the API, the jobs, the reports and the admin tools. Duplicated formulas drift.
4. **Round once**, at the defined step, with the defined mode, and store the result. Never re-round downstream. -> `money-handling.md`
5. **Slabs and tiers**: define boundary behaviour precisely (is 10,000 in the "up to 10,000" slab or the next one?) and test the boundaries.
6. **Minimum and maximum caps** applied in a defined order relative to percentages and taxes.
7. **Accrue at the qualifying event**, in a `payable` account; **pay** on a cycle, moving from payable to the recipient. Two ledger transactions, not one.
8. **Reverse on refund/chargeback**, proportionally for partial refunds, with the same rule version. -> `refunds.md`
9. **Tax is a separate line**, computed on a defined base, with jurisdiction and rate stored. **Verify rates and rules with the business/compliance; never hardcode a rate from memory.**
10. **Idempotent accrual**: unique on `(rule_id, source_transaction_id, beneficiary_id)` so a retried job cannot double-accrue.

## Calculation shape

```ts
type FeeRule = {
  id: string; version: number;
  basis: 'GROSS' | 'NET_OF_REFUNDS' | 'NET_OF_FEES';
  percentBps?: number;         // basis points: 250 = 2.5%
  flatMinor?: bigint;
  minMinor?: bigint; maxMinor?: bigint;
  rounding: 'HALF_UP' | 'HALF_EVEN' | 'FLOOR' | 'CEILING';
  effectiveFrom: string; effectiveTo?: string;
};

export function computeFee(baseMinor: bigint, rule: FeeRule) {
  let fee = 0n;
  if (rule.percentBps) fee += roundWith(rule.rounding, baseMinor * BigInt(rule.percentBps), 10_000n);
  if (rule.flatMinor)  fee += rule.flatMinor;
  if (rule.minMinor && fee < rule.minMinor) fee = rule.minMinor;
  if (rule.maxMinor && fee > rule.maxMinor) fee = rule.maxMinor;
  return { feeMinor: fee, ruleId: rule.id, ruleVersion: rule.version, basis: rule.basis, rounding: rule.rounding };
}
```
Persist the whole returned object alongside the transaction, not just `feeMinor`.

Multi-level commission (agent → distributor → platform) must be computed from a single distribution function whose outputs sum exactly to the pool:
```ts
const shares = distribute(poolMinor, [{ id: 'agent', bps: 6000 }, { id: 'distributor', bps: 3000 }, { id: 'platform', bps: 1000 }]);
assert(shares.reduce((s, x) => s + x.amountMinor, 0n) === poolMinor);   // remainder assigned deterministically
```

## Ledger treatment

```
Accrual (on a qualifying payment):
  DR commission_expense        A       CR commission_payable:agent   A
Payment (on the payout cycle):
  DR commission_payable:agent  A       CR agent_wallet               A
Reversal (source refunded):
  DR commission_payable:agent  A       CR commission_expense         A
  (if already paid: recovery receivable - see reversals.md)
```

## Rule versioning and effective dates
Store rules in a table with `effective_from`/`effective_to`, select the rule that was effective **at the transaction's timestamp**, not at calculation time. Backfilling a rate change over historical transactions is a business decision requiring explicit approval and a full audit record.

## Common mistakes
- Hardcoding 2.5% in three services and one report.
- Changing a rate in config and silently changing historical reports.
- Rounding each line then summing, while the invoice rounds the total — a persistent one-unit dispute.
- Commission computed on gross while the agreement says net of refunds.
- Percentage applied to an already-taxed amount when the agreement says pre-tax.
- No reversal on refund, so partners are paid on cancelled business.
- Duplicate accrual after a job retry.
- Tax rate invented or copied from an old project. **This is a compliance failure, not a bug.**
- Slab boundary off by one unit, wrong for exactly the values customers notice.

## Review checklist
- [ ] Rules stored, versioned, and selected by transaction time
- [ ] Base/basis explicitly defined and documented
- [ ] Single shared calculation module
- [ ] Rounding once, mode recorded, boundaries tested
- [ ] Caps and minimums applied in a defined order
- [ ] Accrual and payment separated in the ledger
- [ ] Idempotent accrual with a unique constraint
- [ ] Reversal on refund/chargeback, proportional for partials
- [ ] Tax base, rate and jurisdiction obtained from the business, stored per record
- [ ] Multi-level shares sum exactly to the pool
