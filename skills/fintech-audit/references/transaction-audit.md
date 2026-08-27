# Transaction, Idempotency and Concurrency Audit

## Purpose
Verify that money operations are atomic, safe to repeat, and correct when several run at once. Covers audit categories F (transaction integrity), G (idempotency) and H (concurrency).

## 1. Atomicity

**Find the transaction boundaries**
```bash
grep -rniE "@Transactional|db\.transaction|beginTransaction|BEGIN;|withTransaction" src/ -A 30
```
For each, check:
- Does it contain **everything** that must be consistent (balance, ledger, transaction row, idempotency record, counters)?
- Does it contain any **network I/O**? Search the block for `http`, `axios`, `fetch`, `client.`, `publish`, `sendMail`.
- Is the ledger write inside or outside?
- Is an event published inside (acts on uncommitted state) or before commit?

**Find the writes that are not in a transaction**
Any balance write outside a transaction, or paired with a ledger write in a separate transaction, is a finding.

**Check affected-row handling**
```bash
grep -rniE "UPDATE .*(balance|status|available_minor)" src/ -A 4 | grep -icE "rowCount|affectedRows|rowsAffected|modifiedCount"
```
A conditional update whose result is never inspected reports success on a no-op. Common and serious.

## 2. Idempotency

**Does it exist?**
```bash
grep -rniE "idempoten|Idempotency-Key|request_id|dedup|unique.*reference" src/ migrations/
```

For every money-moving endpoint, consumer and job:
- Is there a key? Where does it come from?
- Is uniqueness enforced by a **database constraint**, or only by an application `SELECT` first? (Check-then-insert races — this is a finding.)
- Is the idempotency record written in the **same transaction** as the effect?
- Is the request body fingerprinted, so the same key with a different amount is rejected?
- Is the in-flight case handled, or can two concurrent requests with the same key both execute?
- Is the original response replayed?
- Is the key propagated to the provider?
- Is the retention long enough for real client retry windows?
- Is it stored in Redis only? (Eviction re-enables double spending — a finding.)

**Webhook and consumer idempotency**
- Unique constraint on the provider event id?
- Is the *effect* also idempotent (guarded transition), not just the event record?

## 3. Concurrency

**Find read-modify-write on money**
```bash
grep -rniE "(balance|available_minor|held_minor|spent|used|count)\s*(=|-=|\+=)" src/ -B 6
```
Look for the pattern: read → check → compute → write, with an `await` in between and no lock, no version and no conditional `WHERE`.

**Check for locking**
```bash
grep -rniE "FOR UPDATE|SELECT .* LOCK|pessimistic|optimistic|version" src/ migrations/
grep -rniE "SERIALIZABLE|REPEATABLE READ|isolation" src/ config/
```
If `SERIALIZABLE` is set, is there a retry loop for serialization failures? Without one, it just converts races into user-visible errors.

**Check the specific races** — for each, find the code and determine whether it is safe. -> `../../fintech-engineer/references/race-conditions.md`
| Race | Where to look |
| --- | --- |
| Double spend | Wallet debit / withdrawal service |
| Duplicate submit | Payment/payout endpoints |
| Webhook + poll collision | Status transition code |
| Limit bypass | Daily/monthly limit checks (`SELECT SUM` then insert is a finding) |
| Promo over-redemption | Coupon/cashback grant |
| Duplicate wallet creation | First-transaction path; check `UNIQUE (user_id, currency)` |
| Sequence collision | Invoice/receipt numbering (`MAX(id)+1` is a finding) |
| Transfer deadlock | Two-wallet transfer; check lock ordering |
| Over-refund | Refund bounding |
| Cron overlap | Scheduled jobs; check for a claim mechanism |
| Queue redelivery | Consumers; check visibility timeout vs processing time |

**Check the database constraints that would save you anyway**
```bash
grep -rniE "UNIQUE|CHECK|EXCLUDE" migrations/
```
Absence of `CHECK (balance >= 0)` and of unique constraints on business keys turns every application-level race into a real loss.

## 4. Failure and unknown outcomes
```bash
grep -rniE "catch|except" src/ -A 6 | grep -iE "timeout|ETIMEDOUT|ECONNRESET|504"
```
- Is a timeout mapped to `FAILED`? That is a HIGH/CRITICAL finding — the outcome is unknown.
- Does an `UNKNOWN`/`REQUIRES_RECONCILIATION` state exist?
- Are held funds released on a timeout? (They should not be.)
- Is there a status-query path and a reconciler that resolves unknowns?
- Is there any blind retry of a non-idempotent money operation?

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Read-modify-write on a balance | CRITICAL |
| No idempotency on a money endpoint | CRITICAL |
| Idempotency by application check only (no unique constraint) | CRITICAL |
| Idempotency record in a separate transaction from the effect | HIGH |
| Timeout mapped to FAILED with hold released | CRITICAL |
| Blind retry of a payout | CRITICAL |
| External call inside a DB transaction | HIGH |
| Affected rows never checked on a conditional update | HIGH |
| Limit enforced with SUM-then-insert | HIGH |
| No `CHECK (balance >= 0)` | HIGH |
| Cron with no overlap protection | HIGH |
| Event published before commit | HIGH |
| `SERIALIZABLE` with no retry handling | MEDIUM–HIGH |

## Rules
1. Trace the actual interleaving and write it into the finding — a timeline is what makes a race finding undeniable.
2. Check the database constraints; they can make an apparently unsafe code path safe (and their absence makes a safe-looking one dangerous).
3. Look at jobs, admin endpoints and scripts, not just the API.
4. Verify that idempotency records and effects share a transaction.
5. Distinguish "no lock" (may be fine with a conditional update) from "genuinely unsafe".

## Common mistakes
- Reporting a race without showing the interleaving.
- Missing that the update is actually conditional (`WHERE balance >= ?`) and therefore safe.
- Missing that a unique constraint in a migration already prevents the duplicate.
- Assuming a single-process Node app is safe from concurrency.
- Not checking whether `rowCount` is inspected.

## Checklist
- [ ] Every transaction boundary inspected for completeness and for network I/O
- [ ] Ledger and balance writes proven to share a transaction
- [ ] Conditional updates check affected rows
- [ ] Idempotency present, DB-enforced, transactional, fingerprinted, replayed
- [ ] Webhook/consumer dedupe plus idempotent effects
- [ ] Each known race pattern checked against the code
- [ ] Lock ordering and deadlock handling for multi-row operations
- [ ] Constraints present for non-negative balances and once-only facts
- [ ] Timeout produces an UNKNOWN state with holds retained
- [ ] No blind retry of non-idempotent money operations
