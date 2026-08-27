# Example — Changing Wallet Logic

A change that *looks* trivial and is actually CRITICAL. This example exists to show why the risk class comes from the blast radius, not the diff size.

**Task:** "Add a 1% fee on wallet withdrawals, minimum ₹5, maximum ₹50."

---

## The prompt

```
Add a 1% withdrawal fee, minimum ₹5, maximum ₹50.
```

Looks like a two-line change. It is not.

---

## Step 1 — Risk class

```
Risk class: CRITICAL

This changes a financial formula on a money-movement path. It affects what is
debited, what the recipient receives, what the ledger records, what reconciliation
expects, what statements show, and what old mobile clients display.
```

## Step 2 — Questions that must be answered first

Claude asks, because guessing any of these produces a wrong system:

| Question | Why it matters |
| --- | --- |
| Is the fee **on top of** the amount, or deducted from it? | Determines whether the recipient gets 1,250 or 1,237.50 |
| Does the balance check cover amount + fee? | Otherwise withdrawals fail at the provider, not at validation |
| Rounding mode and direction? | 1% of ₹333 = ₹3.33 — who gets the fraction? |
| Is the fee refunded if the withdrawal fails? | It must be — but confirm |
| Is the fee returned on a reversal? | Business decision |
| Does it apply to existing scheduled withdrawals? | Retroactive rate changes are a real dispute source |
| Does the minimum withdrawal amount need raising? | A ₹5 minimum fee on a ₹10 withdrawal is 50% |
| Effective from when? | Historical records must remain explainable |
| Is GST/tax charged on the fee? | Separate line, separate account |

**Do not implement until these are answered.** Proceeding on assumptions here produces a system that has to be unwound.

## Step 3 — Impact analysis (the actual blast radius)

| Area | Impact |
| --- | --- |
| Withdrawal service | Fee calculation, balance check now covers amount + fee |
| Ledger | New posting: `DR merchant_wallet / CR fee_income`, plus tax if applicable |
| Balance validation | Must check `available >= amount + fee`, atomically |
| Min/max validation | Minimum withdrawal may need raising |
| Payout provider request | Provider receives the amount; we debit amount + fee — reconciliation must know |
| Reconciliation | Matcher must expect a difference between debited and transferred |
| Settlement | Fee income accrues; merchant statements change |
| Statements / exports | New fee line; historical rows must not retroactively show a fee |
| Web UI | Review step must show fee and net |
| **Mobile (old versions)** | Show "you will receive X" without the fee — **wrong number on installed apps** |
| Existing tests | Every test asserting exact balances after a withdrawal will fail — correctly |
| Refund/reversal | Is the fee returned? Ledger entries either way |
| Admin tooling | Manual withdrawals must apply the same rule (or explicitly not) |

The mobile row is the one most often missed. Old app versions cannot be updated; either the API must return the fee explicitly (and old clients must already handle an unknown field gracefully), or the rollout waits for adoption.

## Step 4 — Design

```
Rule storage:  fee_rules table, versioned, effective-dated
               { id, type: 'WITHDRAWAL_FEE', percent_bps: 100, min_minor: 500,
                 max_minor: 5000, rounding: 'HALF_UP', effective_from, effective_to }
Selection:     the rule effective at the transaction's created_at — never "current config"
Calculation:   one shared module, used by the API, jobs, admin and reports
               fee = clamp(round(amount * 100 / 10000), min, max)
Storage:       fee_minor, fee_rule_id, fee_rule_version stored on every payout row
Balance check: UPDATE wallets SET available = available - (:amount + :fee)
                WHERE id = :id AND available >= (:amount + :fee)      -- atomic, one statement
Ledger:        DR merchant_wallet (amount+fee) / CR payout_clearing (amount) + CR fee_income (fee)
API:           response gains fee_minor and net_minor (additive, safe)
```

## Step 5 — Rounding, tested explicitly

```ts
// 1% with HALF_UP, min 500, max 5000 (minor units)
[    100n,  500n],   // 1% = 1 -> min applies
[  50000n,  500n],   // 1% = 500 -> exactly the minimum
[  50100n,  501n],   // 1% = 501
[  33333n,  333n],   // 1% = 333.33 -> HALF_UP -> 333
[  33350n,  334n],   // 1% = 333.50 -> HALF_UP -> 334   <- the boundary that matters
[ 500000n, 5000n],   // 1% = 5000 -> exactly the maximum
[1000000n, 5000n],   // capped
```
The `.5` boundary is where fee disputes come from. Test it, and store the rounding mode with the rule.

## Step 6 — Migration and rollout

```
1. Add fee_rules table + seed the rule with effective_from = <cutover>.
2. Add fee_minor, fee_rule_id, fee_rule_version to payouts (nullable — historical rows have no fee).
3. Deploy code that reads the rule and computes the fee, behind a feature flag (off).
4. Update web UI to show the fee. Ship the API fields first so clients can adopt them.
5. Verify old mobile clients tolerate the new response fields.
6. Enable the flag at the agreed effective time.
7. Verify: first withdrawals after cutover have the correct fee, ledger balances,
   fee_income accrues, reconciliation matches.
```
Nullable `fee_minor` matters: reports must show "no fee" for historical rows, not ₹0.00 computed retroactively.

## Step 7 — Tests

- Boundary table above, exactly.
- Balance check covers amount + fee, verified under concurrency.
- Ledger: debits equal credits including the fee leg.
- Withdrawal failure → fee reversed with the amount; wallet restored exactly.
- Historical payout rows render without a fee.
- Rule selection by transaction time, not by current config.
- Existing tests updated deliberately, each change explained in the PR.

## Step 8 — Regression report

```
Regression surface
- Tests affected: 23 (18 updated: expected balances now include the fee)
- API: payouts response adds fee_minor, net_minor (additive)
- Clients: web updated; Android <= 4.1 ignores new fields (verified against the parser)
- Jobs: settlement (fee_income now accrues), reconciliation (debited != transferred)
- Reports: merchant statement gains a fee column; historical rows show blank, not zero
- Verified by: npm run test (412 passed), npm run test:integration (61 passed)
- Not verified: production reconciliation behaviour at cutover (staging only)
```

---

## The lesson
A two-line formula change touched twelve areas and required a versioned rule, a migration, a feature flag and a client-compatibility check. **The risk class comes from the blast radius, not from the diff.**
