# Background Jobs

## Purpose
Run scheduled and deferred financial work — settlements, reconciliation, expiry, retries, statements — reliably, exactly once per intended unit, and observably.

## Principles
- A job that silently stops running is worse than a job that crashes loudly.
- Every job must be idempotent and resumable: it will be re-run, interrupted, and overlapped.
- Jobs move money with no user watching. They deserve *more* rigor than request handlers, not less.

## Rules

1. **Single execution per scheduled unit**, enforced by a database claim or a unique constraint on `(job_name, period)` — not by "we only run one instance".
2. **Idempotent by design**: re-running a completed job must be a no-op; re-running a partial job must resume, not duplicate.
3. **Process in batches with commit per batch**, so a failure at row 90,000 does not lose the first 89,999 (unless the batch is genuinely one atomic financial event).
4. **Bounded work per run** with pagination and a stable ordering key, so a growing backlog does not produce an ever-longer run.
5. **Record every run**: start, end, status, items processed, items failed, and the reason. Expose it.
6. **Alert on absence** — "settlement did not run today" is the alert that catches the most expensive failures. -> `monitoring.md`
7. **Overlap protection**: if the previous run is still going, either skip with a warning or queue — never run both against the same rows.
8. **Timeouts and heartbeats**: a hung job must be detectable and its claim must expire, with the work re-claimable.
9. **Failures do not stop the batch** unless they indicate systemic breakage: record the item, continue, and report failures at the end. Circuit-break if the failure rate is high.
10. **Timezone is explicit** for any date-bounded job. A "daily" job that uses server-local time will double-run or skip on a DST change.
11. **Money-moving jobs follow all money rules**: idempotency keys, ledger entries, guarded transitions, audit records, no direct balance edits.

## Job claim pattern

```sql
CREATE TABLE job_runs (
  id           BIGSERIAL PRIMARY KEY,
  job_name     TEXT NOT NULL,
  period_key   TEXT NOT NULL,            -- '2026-03-14' or '2026-03-14T09:00'
  status       TEXT NOT NULL,            -- CLAIMED | RUNNING | SUCCEEDED | FAILED
  claimed_by   TEXT,
  heartbeat_at TIMESTAMPTZ,
  started_at   TIMESTAMPTZ,
  finished_at  TIMESTAMPTZ,
  processed    INT NOT NULL DEFAULT 0,
  failed       INT NOT NULL DEFAULT 0,
  error        TEXT
);
CREATE UNIQUE INDEX uq_job_period ON job_runs (job_name, period_key);
```
```ts
async function claim(jobName: string, periodKey: string, worker: string) {
  try {
    await db.insert('job_runs', { job_name: jobName, period_key: periodKey,
      status: 'RUNNING', claimed_by: worker, started_at: new Date(), heartbeat_at: new Date() });
    return true;                                    // we own this run
  } catch (e) {
    if (!isUniqueViolation(e)) throw e;
    // reclaim only if the previous owner is clearly dead
    const r = await db.execute(
      `UPDATE job_runs SET claimed_by=$3, heartbeat_at=now(), status='RUNNING'
        WHERE job_name=$1 AND period_key=$2 AND status='RUNNING' AND heartbeat_at < now() - interval '10 minutes'`,
      [jobName, periodKey, worker]);
    return r.rowCount === 1;
  }
}
```

Work-item claiming for parallel workers:
```sql
UPDATE payout_queue SET status='PROCESSING', worker=$1, claimed_at=now()
 WHERE id IN (
   SELECT id FROM payout_queue WHERE status='PENDING'
    ORDER BY created_at FOR UPDATE SKIP LOCKED LIMIT 50)
RETURNING *;
```

## Typical fintech jobs and their hazards

| Job | Hazard | Control |
| --- | --- | --- |
| Settlement | Double settlement on retry | Unique `(merchant, cycle)` |
| Reconciliation | Auto-correcting balances | Corrections through audited paths only |
| Expire pending transactions | Expiring one that actually succeeded | Query the provider first; guarded transition |
| Retry failed payouts | Double payment | Never retry UNKNOWN; only retry confirmed failures |
| Cashback grant | Duplicate credit | Unique `(campaign, user, source_txn)` |
| Statement generation | Numbers change after the fact | Generate from stored, frozen components |
| Interest/fee accrual | Re-running double-charges | Unique `(account, period)` |
| Data retention purge | Deleting financial records | Explicit exclusion list; archive not delete |
| Balance snapshot | Snapshot mid-transaction | Take within a consistent read/snapshot |

## Common mistakes
- `@Scheduled` on every instance of a horizontally scaled service, running the job N times.
- Cron drift and DST causing a "daily" job to run twice or skip a day.
- Loading a million rows into memory, then OOM-ing at 80%.
- One failed row aborting the entire batch and rolling back completed work.
- No record of runs, so nobody notices a job stopped three weeks ago.
- A job that expires "stuck" transactions without checking the provider — cancelling real money movements.
- Job writing balances directly with SQL because "it's just a script".
- Retrying failed payouts indiscriminately, including ones with unknown outcomes.
- No heartbeat, so a hung job holds its claim forever and the work never runs again.

## Review checklist
- [ ] Single execution per period enforced in the database
- [ ] Idempotent and resumable; re-run is a no-op or a safe continuation
- [ ] Batched with per-batch commits and stable ordering
- [ ] Run records with counts, status and errors; exposed and queried
- [ ] Absence alerting configured
- [ ] Overlap and hung-job handling with heartbeats and claim expiry
- [ ] Item failures isolated; systemic failure breaks the circuit
- [ ] Timezone explicit and DST-safe
- [ ] Money movement follows all money rules, including ledger and audit
