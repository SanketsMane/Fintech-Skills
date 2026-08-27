# Financial Logic Audit

## Purpose
Verify that the money is right: representation, arithmetic, ledger integrity, balances, settlement and reconciliation.

## 1. Money representation
```bash
grep -rniE "float|double|real\b" migrations/ db/ src/ | grep -iE "amount|balance|price|fee|total"
grep -rniE "parseFloat|Number\(|\.toFixed\(|Math\.round" src/ | grep -iE "amount|balance|fee|price"
```
Check:
- Column types in the **migrations**, not the ORM model.
- The **driver mapping** — many drivers return `DECIMAL` as a JS number or a string; a correct schema with a lossy driver is still float money.
- The **API boundary** — a decimal serialized as a JSON number is parsed as a double by clients.
- Whether one representation is used consistently, or two coexist.

Float anywhere on a money path is **CRITICAL** — it is silent and cumulative.

## 2. Currency
- Is currency stored with every amount?
- Can two currencies meet in an arithmetic operation? Is there a guard?
- Are decimal places derived per currency or hardcoded to 2?
- Are FX conversions stored with the rate, source, timestamp and both legs?

## 3. Rounding
- Where does rounding happen? How many times per calculation?
- Is the mode explicit and consistent?
- Is a remainder from division or percentage assigned deterministically, or lost?
- Do split functions assert that parts sum to the total?

Test the boundaries yourself against the code: 33.33 split three ways, 2.5% of 10,050, a fee on an amount that does not divide evenly.

## 4. Ledger
- Does a double-entry ledger exist at all? If the system has only a `transactions` table and a `balance` column, that is a significant HIGH/CRITICAL structural finding.
- Do entries balance per transaction group? Is that asserted anywhere?
- Are entries immutable — enforced by a trigger or permissions, or only by convention?
- Is every balance change accompanied by entries **in the same transaction**?
- Do system accounts exist (clearing, suspense, fee income, cashback expense)? Does every credit have a counter-account?

```bash
grep -rniE "ledger|journal|double.?entry|posting" src/ migrations/ | head -30
grep -rniE "UPDATE .*ledger|DELETE .*ledger" src/ migrations/
```

## 5. Balance integrity
- Is the stored balance reconciled against the ledger? On what schedule? With what alert threshold?
- Is any balance authorized from a cache?
- Are there paths that write a balance without entries (admin tools, jobs, scripts, migrations)?
- Is non-negative enforced by a database constraint?

```bash
grep -rniE "CHECK\s*\(.*balance|CHECK\s*\(.*>= *0" migrations/
grep -rniE "redis|cache" src/ | grep -iE "balance|limit"
```

## 6. Calculations
For every fee, commission, cashback, tax and interest formula:
- Is the rule versioned and effective-dated, or hardcoded?
- Is the base defined (gross / net of refunds / net of fees / pre- or post-tax)?
- Is the formula duplicated anywhere? Compare the copies literally — they usually differ.
- Are caps and minimums applied in a defined order?
- Are slab boundaries correct and tested?
- Is the rule version stored on each computed record, so history stays explainable?

## 7. Refunds, reversals, settlement
- Is the refund amount bounded atomically against the original?
- Is the original preserved, or mutated to `REFUNDED`?
- Are cashback/commission reversed proportionally on refund?
- Is settlement idempotent per cycle (unique constraint)?
- Are all settlement components stored, or recomputed at display time?
- Is negative net handled?

## 8. Reconciliation
- Does it exist for every provider and every flow, including payouts?
- Are amounts compared, or only counts?
- Are unmatched items persisted with an owner and an age, or only logged?
- Does anything auto-correct balances? (That is a finding — it hides bugs.)

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Float money anywhere on the path | CRITICAL |
| Balance changed without ledger entries | CRITICAL |
| No ledger at all | HIGH–CRITICAL (by product) |
| Ledger entries mutable | CRITICAL |
| No reconciliation between ledger and balance | HIGH |
| Balance authorized from cache | CRITICAL |
| Refund not bounded atomically | CRITICAL |
| Duplicated fee formulas that differ | HIGH |
| Rounding applied more than once | HIGH |
| Rule not versioned; history unexplainable | HIGH |
| Remainder from splits lost | HIGH |
| No reconciliation with the provider | HIGH |
| Reconciliation auto-corrects balances | HIGH |
| No non-negative constraint | HIGH |

## Rules
1. Read the migrations for money column types; do not trust the model.
2. Check the driver's type mapping — this is where "we use DECIMAL" quietly becomes a float.
3. Compare duplicated formulas character by character.
4. Verify constraints in the schema, not in the ORM definition.
5. Compute a couple of boundary cases by hand against the code and report exact expected vs actual.

## Common mistakes
- Accepting "we store DECIMAL" without checking serialization and the driver.
- Missing a second fee implementation in a report or an export.
- Reporting "no ledger" for a product where a single-entry model is a deliberate, documented choice — assess, then state the risk.
- Not checking whether admin adjustment paths write ledger entries.
- Confirming reconciliation exists without checking that it compares **amounts** and that anyone acts on the output.

## Checklist
- [ ] Money types verified in migrations, driver and API boundary
- [ ] Currency stored and cross-currency arithmetic prevented
- [ ] Rounding: single step, explicit mode, remainder assigned, boundaries tested
- [ ] Ledger present, balanced, immutable, transactional with balance changes
- [ ] Every credit has a counter-account; system accounts exist
- [ ] Balance-vs-ledger reconciliation with zero-tolerance alerting
- [ ] No cached value authorizes money movement
- [ ] Calculation rules versioned, single-sourced, base defined
- [ ] Refund/reversal bounded and cascading correctly
- [ ] Provider and bank reconciliation exist and compare amounts
