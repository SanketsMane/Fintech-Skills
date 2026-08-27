# Database Audit

## Purpose
Verify that the schema enforces financial invariants, that queries are safe and indexed, and that migrations cannot lose money.

## 1. Read the actual DDL
Not the ORM models — the migrations, and where possible the live schema.
```bash
ls migrations/ db/migrate/ prisma/migrations/ 2>/dev/null
grep -rniE "CREATE TABLE|ALTER TABLE" migrations/ | head -50
```

For every financial table (`wallets`, `ledger_entries`, `transactions`, `payouts`, `settlements`, `refunds`, `idempotency_keys`):

| Check | Finding if absent |
| --- | --- |
| Money column exact type (`NUMERIC`/`DECIMAL`/`BIGINT` minor units) | CRITICAL if float |
| Money `NOT NULL` | HIGH |
| `CHECK (balance >= 0)` where required | HIGH |
| `CHECK (amount > 0)` on transaction amounts | MEDIUM |
| Currency column, `NOT NULL`, constrained | HIGH |
| Unique constraint on every once-only business key | CRITICAL |
| Foreign keys declared | MEDIUM |
| FK columns indexed | MEDIUM |
| `ON DELETE RESTRICT` on financial parents | HIGH if CASCADE |
| Status column constrained (enum/check/FK) | MEDIUM |
| Timestamps `TIMESTAMPTZ` / UTC, `NOT NULL` | MEDIUM |
| Ledger immutability (trigger or permissions) | HIGH |
| No soft-delete/delete path on financial records | HIGH |

Missing unique constraints are the most consequential finding here — they are what actually prevent duplicate credits when the application logic fails.

## 2. Query safety and performance
```bash
grep -rniE "query\(.*\$\{|\+ *req\.|format\(|f\"SELECT" src/            # injection
grep -rniE "SELECT \*" src/ | head -20
grep -rniE "findAll|findMany|\.find\(\)" src/ | head -30                # unbounded reads
grep -rniE "N\+1|include|join|populate|eager" src/ | head -20
```
Check:
- Parameterized everywhere; identifiers from allowlists.
- Unbounded queries on large tables (exports, reports, reconciliation) — pagination or streaming?
- N+1 patterns on transaction lists.
- Indexes matching the actual `WHERE`/`ORDER BY` on hot paths (transaction list by user+date, reconciliation by provider_ref, idempotency lookup).
- Any query on a replica used for a **decision** (replication lag makes this unsafe for money).

## 3. Migrations
```bash
grep -rniE "DROP COLUMN|DROP TABLE|RENAME|ALTER COLUMN.*TYPE|DELETE FROM|TRUNCATE" migrations/
```
For each destructive or type-changing migration:
- Was it expand/contract, or an in-place change?
- Was there a verification step?
- Is it reversible? Is there a down migration and has it been tested?
- Does any migration `DELETE` financial rows?
- Does any migration change money values (a backfill/conversion)? Was it verified?
- Are migrations run automatically at deploy? Is the old code compatible with the new schema during the rollout?

## 4. Data integrity in practice
If you have database access (say so if you do not), run the invariant checks:
```sql
-- negative balances
SELECT count(*) FROM wallets WHERE available_minor < 0 OR held_minor < 0;
-- unbalanced ledger transactions
SELECT transaction_id FROM ledger_entries GROUP BY transaction_id
 HAVING SUM(CASE WHEN direction='DEBIT' THEN amount_minor ELSE -amount_minor END) <> 0;
-- duplicate business keys where a constraint is missing
SELECT idempotency_key, count(*) FROM payouts GROUP BY 1 HAVING count(*) > 1;
-- stuck transactions
SELECT status, count(*), min(created_at) FROM transactions
 WHERE status IN ('PENDING','PROCESSING') GROUP BY 1;
-- orphans
SELECT count(*) FROM ledger_entries le LEFT JOIN transactions t ON t.id = le.transaction_id WHERE t.id IS NULL;
```
Without access, state that these were not run and that the schema-level findings are therefore theoretical rather than confirmed.

## 5. Backups and retention
- Are backups taken, and has a restore been tested?
- Is a backup taken before migrations that touch money?
- Does any retention/purge job delete financial records? (Should archive, not delete.)
- Is production data copied to non-production environments? (A privacy finding. -> `privacy-audit.md`)

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Float money column | CRITICAL |
| Missing unique constraint on an idempotency/business key | CRITICAL |
| `ON DELETE CASCADE` through financial tables | CRITICAL |
| Ledger entries mutable/deletable | CRITICAL |
| SQL injection | CRITICAL |
| Migration that changes money values with no verification | CRITICAL |
| No `CHECK (balance >= 0)` | HIGH |
| Purge job deleting financial records | HIGH |
| Money decision made against a replica | HIGH |
| Unindexed FK / hot-path column | MEDIUM |
| Unbounded query on a large table | MEDIUM |
| Untested down migrations | MEDIUM |

## Rules
1. Read migrations, not models. State clearly if you could not verify the deployed schema.
2. List each missing constraint individually with the table and the invariant it would enforce.
3. Check whether the application enforces something the database does not — that is a HIGH finding regardless of current correctness, because the next code path will bypass it.
4. Run the invariant queries if you have access; report the actual numbers.
5. Do not report ORM-declared uniqueness as a database constraint unless the migration creates it.

## Common mistakes
- Trusting `@Unique` in an ORM model that was never migrated.
- Missing a raw-SQL path in an otherwise ORM codebase.
- Reporting missing indexes without knowing the query patterns.
- Confusing a soft-delete column on a non-financial table with a financial-record deletion risk.
- Not checking whether migrations run automatically during deploy.

## Checklist
- [ ] Actual DDL read; money types, nullability and checks verified
- [ ] Unique constraints present for every once-only fact
- [ ] FKs declared, indexed, non-cascading on financial parents
- [ ] Ledger immutability enforced at the database level
- [ ] Queries parameterized; identifiers allowlisted
- [ ] Hot-path indexes present; unbounded queries identified
- [ ] Migrations expand/contract, reversible, verified, non-destructive
- [ ] Invariant queries run (or explicitly not run, with reason)
- [ ] Backups, restore testing and retention behaviour assessed
