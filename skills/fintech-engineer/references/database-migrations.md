# Database Migrations

## Purpose
Change the schema of a live financial system without downtime, without data loss and without breaking the version of the application that is still running.

## Principles
- During a deploy, **two versions of the code run against one schema.** Every migration must be compatible with both.
- Financial data is irreplaceable. A migration that can lose it is unacceptable regardless of convenience.
- Every migration has a reverse — or a documented, tested reason why it does not and what the recovery is instead.

## The expand → migrate → contract pattern

```
1. EXPAND    Add the new nullable column / new table / new index. Old code ignores it.
2. DUAL      Deploy code that writes BOTH old and new, reads old.
3. BACKFILL  Populate the new column in batches, verified.
4. SWITCH    Deploy code that reads new, still writes both.
5. CONTRACT  Stop writing old. Later, drop the old column.
```
Each step is a separate, independently deployable and reversible release. For a money column, never compress these into one step.

## Rules

1. **Never rename or drop a column in the same release that stops using it.** Rename = add + backfill + switch + drop, across releases.
2. **Never change a money column's type in place.** Add the new column, backfill with verification, switch, then drop.
3. **All migrations are versioned, in source control, applied by a tool** — never by hand on a production console.
4. **Test on a production-sized copy.** A migration that takes 200ms on 1,000 rows can take 40 minutes and lock a table at 200 million.
5. **Avoid long locks**: use `CREATE INDEX CONCURRENTLY` (Postgres) / online DDL (MySQL 8), add `NOT NULL` via a `CHECK NOT VALID` then `VALIDATE`, and set `lock_timeout` so a migration fails fast rather than queueing every transaction behind it.
6. **Backfill in batches** with a bounded rate, committing per batch, resumable, and idempotent.
7. **Verify before contracting**: count rows, compare aggregates, and check invariants (sums must match) before dropping anything.
8. **Migrations that touch money are CRITICAL changes** — they require impact analysis, a dry run, a verification query, a rollback plan and a backup taken immediately before.
9. **Never `DELETE` financial rows in a migration.** Archive instead.
10. **Adding a constraint to existing data**: validate first with a `SELECT` that finds violations, fix them through the normal audited path, then add the constraint.
11. **Deploy order matters**: schema-first for additive changes, code-first for removals. State the order in the release notes.

## Implementation guidance

```sql
-- 1. EXPAND (safe, instant)
ALTER TABLE transactions ADD COLUMN amount_minor BIGINT;

-- 3. BACKFILL in batches, resumable and verifiable
UPDATE transactions
   SET amount_minor = (amount * 100)::BIGINT      -- verify this cast is exact for your data first
 WHERE amount_minor IS NULL
   AND id IN (SELECT id FROM transactions WHERE amount_minor IS NULL ORDER BY id LIMIT 5000);
-- repeat until 0 rows; monitor replication lag between batches

-- VERIFY before switching
SELECT count(*) FROM transactions WHERE amount_minor IS NULL;                       -- must be 0
SELECT count(*) FROM transactions WHERE amount_minor <> (amount * 100)::BIGINT;     -- must be 0
SELECT sum(amount)::numeric * 100 - sum(amount_minor) FROM transactions;            -- must be 0

-- 5. CONTRACT (only after the new column has been read in production for a full cycle)
ALTER TABLE transactions ALTER COLUMN amount_minor SET NOT NULL;
-- much later, and separately:
ALTER TABLE transactions DROP COLUMN amount;
```

Safe constraint addition on a large table (Postgres):
```sql
ALTER TABLE wallets ADD CONSTRAINT ck_non_negative CHECK (available_minor >= 0) NOT VALID;  -- instant
-- fix any violations through the audited adjustment path, then:
ALTER TABLE wallets VALIDATE CONSTRAINT ck_non_negative;                                    -- no exclusive lock
```

## Pre-flight checklist for a money migration
- [ ] Impact analysis written -> `impact-analysis.md`
- [ ] Backup taken and its restore path verified
- [ ] Tested against a production-sized dataset with timing recorded
- [ ] Batch size and rate chosen; replication lag monitored
- [ ] Verification queries written **before** the migration
- [ ] Rollback script written and tested
- [ ] Old code compatible with the new schema (and vice versa)
- [ ] Maintenance window or online strategy decided
- [ ] Deploy order documented

## Common mistakes
- `ALTER TABLE ... RENAME COLUMN` shipped with the code that uses the new name — the old pods break instantly.
- `ADD COLUMN NOT NULL DEFAULT` on a huge table in an older engine, rewriting the whole table under an exclusive lock.
- Single `UPDATE` over 50 million rows, blocking writes and blowing up replication.
- Float → decimal conversion done in one shot with no verification, silently rounding values.
- `CASCADE` drop that removes ledger data.
- No rollback plan, discovered at 2am.
- Migration tested only on an empty local database.
- Backfill run from an application script with no batching, no resumability and no progress tracking.
- Constraint added directly and blocking for 20 minutes because existing rows are scanned under a lock.

## Review checklist
- [ ] Expand/contract pattern used; each step independently deployable
- [ ] Compatible with both running code versions
- [ ] No in-place type changes on money columns
- [ ] Batched, resumable, rate-limited backfill
- [ ] Verification queries prepared and executed
- [ ] Locking behaviour understood for the specific engine and table size
- [ ] Rollback script written and tested
- [ ] Backup taken before execution
- [ ] No financial data deleted
