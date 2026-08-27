# Audit Report Format

## Purpose
Produce a report that a team can act on immediately and that a reviewer can trust.

## Structure

```
1. Executive summary
2. Scope and access
3. Money map
4. Findings (CRITICAL → INFO)
5. Coverage table
6. Unknowns and access needed
7. Remediation sequence
8. What is done well
```

## 1. Executive summary
Six to ten lines, written for someone who will read nothing else:
```
Audited: <repos/services>, commit <sha>, on <date>.
Findings: 3 CRITICAL, 7 HIGH, 11 MEDIUM, 6 LOW, 4 INFO.

The three issues that matter most:
1. Wallet debits use a read-then-write pattern with no lock or constraint
   (wallet.service.ts:142) — concurrent withdrawals can overdraw an account.
2. The PSP webhook handler credits the amount from the payload without matching
   it to the local payment record (webhook.controller.ts:88) — a forged or replayed
   webhook credits arbitrary amounts.
3. Payout timeouts are recorded as FAILED and the hold is released
   (payout.service.ts:203) — money can leave the platform while our records say it did not.

Production readiness: NOT READY. The three findings above allow unauthorized
money movement and must be fixed and tested before release.
```
Be direct. If the system is not ready, say so plainly.

## 2. Scope and access
```
In scope:      api-service (main@a1b2c3d), worker-service, database migrations
Out of scope:  infrastructure, mobile apps, provider configuration
Access:        source code and migrations only
Not verified:  production configuration, live provider behaviour, deployed
               network policy, actual database state and constraints as deployed
```

## 3. Money map
The diagram from `audit-methodology.md`, plus a table:
| Flow | Entry | Atomic? | Idempotent? | Reconciled? | Findings |
| --- | --- | --- | --- | --- | --- |
| Card top-up | POST /payments | Yes | Yes (key) | Daily | — |
| Wallet transfer | POST /transfers | **No** | No | No | F-001, F-004 |
| Payout | POST /payouts | Partial | Yes | No | F-002, F-007 |

This table alone often tells the team more than the finding list.

## 4. Findings

```markdown
### [CRITICAL] F-001 — Wallet debit is not concurrency-safe

- **Class:** CONFIRMED BUG
- **Confidence:** High
- **Location:** `src/services/wallet.service.ts:138-152`, `src/db/migrations/003_wallets.sql`
- **Risk score:** L5 × I5 × D4 × B4/5 = 80

**Evidence**
```ts
// wallet.service.ts:138
const wallet = await this.repo.findById(walletId);
if (wallet.balance < amount) throw new InsufficientFunds();
wallet.balance -= amount;                      // read-modify-write across an await
await this.repo.save(wallet);
```
`003_wallets.sql` defines `balance NUMERIC(18,2) NOT NULL` with no `CHECK (balance >= 0)`
and no version column.

**Problem**
The balance check and the write are separate statements with no lock, no conditional
update and no database constraint. Two concurrent requests both read the same balance,
both pass the check, and both write.

**Why it matters**
A user can withdraw more than they hold. The platform absorbs the loss, and nothing
detects it because no reconciliation job compares the ledger to the balance.

**Scenario**
1. Wallet balance 10,000. Attacker sends 5 parallel withdrawal requests of 10,000.
2. All five read balance = 10,000 and pass the check.
3. All five write balance = 0; five payouts of 10,000 are initiated.
4. Loss: 40,000. No alert fires.

**Fix**
Replace with an atomic conditional update and enforce the invariant in the database:
```sql
UPDATE wallets SET balance = balance - $1
 WHERE id = $2 AND balance >= $1;
-- check rowCount === 1, else InsufficientFunds
ALTER TABLE wallets ADD CONSTRAINT ck_balance_non_negative CHECK (balance >= 0);
```

**Tests required**
- Integration test: 20 parallel withdrawals against a real database; exactly one succeeds.
- Test that the database rejects a direct negative-balance update.
- Ledger assertion: derived balance equals stored balance after the test.

**Regression risk**
Callers currently receive a thrown `InsufficientFunds`; the new path returns
`rowCount === 0` and must throw the same error. Check all four call sites
(`wallet.service.ts`, `payout.service.ts:88`, `admin.controller.ts:210`, `jobs/sweep.ts:44`)
— the admin and job paths bypass this service entirely and need the same treatment.
```

Every finding carries: id, severity, class, confidence, location, evidence, problem, why it matters, scenario, fix, tests, regression risk.

## 5. Coverage table
| Category | Status | Notes |
| --- | --- | --- |
| Authentication | Audited | |
| Authorization | Audited | |
| Financial logic | Audited | |
| Transaction integrity | Audited | |
| Concurrency | Audited | |
| Database integrity | **Partial** | Deployed constraints not verified — migrations only |
| Deployment | **Skipped** | No access to infrastructure configuration |
| Mobile | **Skipped** | Out of scope |

Never leave a category out silently.

## 6. Unknowns
```
- Whether the deployed database matches the migrations (no DB access)
- Whether a WAF or gateway enforces rate limiting (no infra access)
- The PSP's idempotency window (not documented in the repo; needs vendor confirmation)
- Whether alerts exist for the reconciliation job (no monitoring access)
```
Each unknown names what access would resolve it.

## 7. Remediation sequence
| Order | Finding | Why now | Depends on |
| --- | --- | --- | --- |
| 1 | F-001 | Active money-loss path | — |
| 2 | F-002 | Forged webhook credits | — |
| 3 | F-003 | Timeout strands money | F-001 (shared hold logic) |
| 4 | F-005 | No reconciliation to detect 1–3 | F-001 |

## 8. What is done well
State it honestly — it tells the team what to protect during refactoring:
```
- Idempotency keys are correctly enforced by a unique constraint on the payments table.
- Provider clients are wrapped behind an interface with explicit timeouts.
- Money is stored as NUMERIC and parsed as a decimal type throughout the API layer.
```

## Rules
- Order by severity, not by file.
- Quote real code; never paraphrase evidence.
- One finding per issue; do not bundle three problems into one item.
- Give file:line for everything.
- Separate confidence from severity.
- No vague findings ("improve error handling"). Name the file, the case, the fix.
- Say plainly whether the system is production-ready.

## Common mistakes
- A wall of findings with no summary and no ordering.
- Vague items with no location.
- Bundling unrelated issues.
- Reporting linter output as findings.
- No coverage table, so the reader cannot tell what was not looked at.
- Omitting positives, making the report feel adversarial and easier to dismiss.
- Overstating confidence to make a finding land.
