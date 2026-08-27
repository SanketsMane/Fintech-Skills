# Example — Bug Fix Workflow

How Claude should approach a reported financial bug: diagnose before changing, and never guess at money.

**Report:** "Some users are getting double cashback. Finance found ₹42,000 of duplicate credits last month."

---

## The prompt

```
Users are getting duplicate cashback credits. Finance found ~₹42,000 of duplicates
last month. Find out why and fix it.
```

"find out why" plus an existing-system investigation → `fintech-audit` behaviour first, then `fintech-engineer` for the fix.

---

## Step 1 — Do not start editing

The wrong move is to open `cashback.service.ts` and add a check. Claude first establishes **what actually happened**.

```
Before changing anything I need to understand the duplication mechanism.
There are several ways this happens, and the fix differs for each:
  1. Webhook redelivery with no dedupe
  2. Job re-run with no idempotency
  3. Race between two concurrent grants
  4. Cashback granted on both payment.captured and payment.settled
  5. Retry after a timeout where the first attempt had actually succeeded
```

## Step 2 — Get evidence

```sql
-- what does a duplicate actually look like?
SELECT user_id, source_transaction_id, count(*), array_agg(id), array_agg(created_at)
  FROM cashback_grants
 GROUP BY 1, 2 HAVING count(*) > 1
 ORDER BY 3 DESC LIMIT 20;

-- time gap between the duplicates tells you the mechanism
SELECT source_transaction_id,
       max(created_at) - min(created_at) AS gap
  FROM cashback_grants GROUP BY 1 HAVING count(*) > 1
 ORDER BY 2 LIMIT 20;
```

Interpretation:
- **Gap < 1 second** → concurrency race, or duplicate webhook delivered twice in parallel.
- **Gap ≈ minutes** → provider webhook retry, or a job re-run.
- **Gap ≈ hours/days** → two different triggering events (e.g. `captured` and `settled`).

## Step 3 — Confirm the mechanism in the code

```bash
grep -rn "cashback" src/ --include=*.ts | grep -iE "grant|credit|award"
grep -rn "UNIQUE" migrations/ | grep -i cashback
grep -rn "webhook" src/ | grep -iE "cashback|payment.captured|payment.settled"
```

Found (example):
```ts
// cashback.service.ts:88
const existing = await repo.findOne({ userId, sourceTransactionId });
if (existing) return existing;                       // check-then-insert — races
await repo.insert({ userId, sourceTransactionId, amountMinor });
```
and no unique index in the migrations.

**Root cause CONFIRMED:** check-then-insert with no database constraint. Two concurrent webhook deliveries both find nothing and both insert.

## Step 4 — Report before fixing

```
Root cause (CONFIRMED): cashback.service.ts:88 checks for an existing grant with a
SELECT and then INSERTs. There is no unique constraint (migrations/019 creates the
table without one). Concurrent webhook deliveries — Razorpay retries within seconds —
both pass the check.

Evidence: 61 duplicate pairs, 58 of them created within 900ms of each other.

Scope: 61 duplicate grants, ₹42,150 total, between 2026-02-01 and 2026-02-28.

Two separate pieces of work:
  1. Fix the defect (prevent new duplicates)
  2. Remediate the existing 61 duplicates (a money correction — needs your decision
     on whether to claw back, and it must go through an audited adjustment path)
```

Do not silently do #2. Reversing customer credits is a business decision.

## Step 5 — Fix the defect

```sql
-- migration: add the constraint the design always needed
CREATE UNIQUE INDEX CONCURRENTLY uq_cashback_once
  ON cashback_grants (campaign_id, user_id, source_transaction_id);
```
```ts
// insert first, handle the violation - no check-then-insert
try {
  const grant = await repo.insert({ campaignId, userId, sourceTransactionId, amountMinor });
  await creditWallet(tx, grant);              // same transaction as the grant + ledger entries
  return grant;
} catch (e) {
  if (isUniqueViolation(e)) return repo.findOne({ campaignId, userId, sourceTransactionId });
  throw e;
}
```
**Before adding the index**, check for existing duplicates — the index creation will fail otherwise. That is the moment to surface the remediation decision.

## Step 6 — Test that fails before, passes after

```ts
it('grants cashback exactly once under concurrent webhooks', async () => {
  const results = await Promise.allSettled(
    Array.from({ length: 10 }, () => grantCashback({ campaignId, userId, sourceTransactionId })),
  );
  expect(results.filter(r => r.status === 'fulfilled')).toHaveLength(10);   // all return the same grant
  expect(await countGrants({ userId, sourceTransactionId })).toBe(1);
  expect(await walletBalance(userId)).toBe(startingBalance + cashbackMinor);
  await expectLedgerBalanced(userId);
});
```
Name it after the incident so it is never removed casually.

## Step 7 — Look for the same defect elsewhere

Check-then-insert is a pattern, not a one-off:
```bash
grep -rn "findOne" src/ -A 4 | grep -B 3 -iE "insert|create|save"
```
Report every other instance found on a money path. This is where a bug fix earns its real value.

## Step 8 — Regression and readiness

- Regression surface: cashback grant, campaign budget counters, wallet balance, statements, the reconciliation job.
- Add a monitoring alert on duplicate business keys so this class of defect is detected in hours, not a month.
- Report what was run and what remains unverified.

---

## The pattern to reuse
1. Diagnose before editing; state the candidate mechanisms.
2. Get evidence from data, then confirm in code.
3. Report root cause, scope and monetary impact **before** fixing.
4. Separate "fix the defect" from "correct the money" — the second needs a human decision.
5. Fix at the strongest level available (a database constraint, not an application check).
6. Add a failing-then-passing test named after the incident.
7. Search for the same pattern elsewhere.
8. Add detection so it cannot hide next time.
