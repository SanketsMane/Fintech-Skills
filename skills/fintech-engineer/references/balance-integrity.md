# Balance Integrity

## Purpose
Guarantee that every balance the system shows or acts on is correct, explainable, and consistent with the ledger — and detect divergence within minutes, not months.

## Principles
- A balance is a **derived fact**. Stored balances are an optimization that must be continuously verified.
- Silent drift is the worst failure mode in fintech: no error, no alert, and by the time it is found, thousands of transactions depend on it.
- Never authorize money movement against a value you did not read authoritatively inside the same transaction.

## Rules

1. **Ledger is truth; stored balance is a cache.** On divergence, alert and investigate — never auto-correct by overwriting the balance.
2. **Read the balance for a spending decision inside the same transaction as the debit**, or use a guarded conditional update so the read and the decision are one operation.
3. **Never authorize from cache.** Redis balances are for display, never for a spend decision, and must be invalidated on every change. -> `caching.md`
4. **Balance changes are always relative** (`balance + delta`), never absolute assignment.
5. **Non-negative is a database constraint**, not an application check.
6. **Every balance-affecting path writes ledger entries** — including admin adjustments, migrations, backfills and manual corrections.
7. **Reconcile continuously**: a job compares derived ledger balance to the stored balance for every account, on a schedule proportional to risk (high-value accounts more often).
8. **Corrections are compensating transactions** with a reason code, an actor, and an approval trail. Never a direct `UPDATE`.
9. **Display balances carry an "as of" moment** and clearly separate available/pending/held.
10. **Alert on any divergence, however small.** A one-unit mismatch is a bug, not a rounding artefact.

## Detecting drift

```sql
-- per-account divergence (run on a schedule; alert on any row)
WITH derived AS (
  SELECT account_id, currency,
         SUM(CASE WHEN direction='CREDIT' THEN amount_minor ELSE -amount_minor END) AS ledger_minor
    FROM ledger_entries GROUP BY account_id, currency
)
SELECT w.id, w.currency, w.available_minor + w.held_minor AS stored, d.ledger_minor,
       (w.available_minor + w.held_minor) - d.ledger_minor AS diff
  FROM wallets w
  JOIN ledger_accounts la ON la.owner_id = w.owner_id AND la.currency = w.currency
  JOIN derived d ON d.account_id = la.id AND d.currency = w.currency
 WHERE (w.available_minor + w.held_minor) <> d.ledger_minor;
```

Other invariants to assert on a schedule:
- No negative `available_minor` or `held_minor`.
- `held_minor` equals the sum of open holds (in-flight payouts/authorizations).
- Sum of all user wallet balances equals the platform's liability account.
- Sum of all balances change per day equals the net of ledger entries for that day.
- Clearing accounts trend to zero; suspense is bounded and shrinking.

## Where drift comes from
| Cause | Prevention |
| --- | --- |
| Balance updated without ledger entries | One service method; no direct SQL updates outside it |
| Ledger written outside the balance transaction | Same DB transaction, always |
| Race condition on read-modify-write | Guarded atomic updates |
| Duplicate processing | Idempotency keys + unique constraints |
| Rounding applied inconsistently | Single rounding step, stored result |
| Manual production SQL fix | Prohibit; use an audited adjustment API |
| Partial rollback of a multi-step flow | Single transaction or compensating entries |
| Migration/backfill touching balances | Treat as CRITICAL; write ledger entries; verify before and after |

## Adjustment API (the only sanctioned correction path)
```
POST /internal/adjustments
{ wallet_id, amount_minor, currency, direction, reason_code, reference, notes }
```
Requirements: dedicated permission, maker-checker above a threshold, mandatory reason code, ledger entries against a designated `adjustment`/`write_off` account, full audit record, alert to finance. No production console access to balances.

## Common mistakes
- A "recalculate balances" script that overwrites stored balances from the ledger — it hides the bug and destroys the evidence.
- Comparing balances with a tolerance.
- Reconciling only user wallets and never the system/clearing accounts.
- Nightly-only reconciliation on a high-volume platform: 24 hours of compounding drift.
- Caching the balance in the session or in the JWT.
- Trusting a balance read at the start of a request for a decision made 300ms later.
- Backfilling a new column from a stale replica.

## Review checklist
- [ ] Spend decisions use an authoritative read or a guarded update in one transaction
- [ ] No cached balance authorizes money movement
- [ ] Relative updates only; DB-level non-negative constraint
- [ ] Every balance path writes ledger entries, including admin and jobs
- [ ] Continuous reconciliation job with alerting on any non-zero diff
- [ ] Holds reconcile against open in-flight operations
- [ ] Corrections only via an audited adjustment API with maker-checker
- [ ] Clearing/suspense monitored and bounded
- [ ] Display distinguishes available/pending/held with an as-of time
