# Reconciliation

## Purpose
Prove, continuously, that what your system believes about money matches what the providers and banks believe — and resolve every difference.

## Principles
- **If you cannot reconcile it, you do not know it.** Unreconciled money is money you may already have lost.
- Reconciliation is a product feature, not an ops afterthought. It needs code, storage, alerting and a UI.
- Every unmatched item is a task with an owner, not a log line.
- Automate the matching; escalate the exceptions.

## The three reconciliations

1. **Internal**: stored balances vs ledger entries. Runs continuously. -> `balance-integrity.md`
2. **Provider**: your transactions vs the PSP's report/API, by count and by amount, per day.
3. **Bank**: provider settlement advice vs actual bank credits/debits in your account.

All three are required. Passing (1) while failing (2) means your books are internally consistent and externally wrong.

## Matching algorithm

```
1. Ingest the provider report (file or API) into a staging table, immutably, with a batch id.
2. Match on the strongest key available, in order:
     a. provider_ref  (exact, expected)
     b. our reference passed to the provider
     c. (amount, currency, date, instrument suffix) fuzzy - manual review required
3. Classify every row:
     MATCHED               - amounts and statuses agree
     AMOUNT_MISMATCH       - matched by reference, different amount
     STATUS_MISMATCH       - we say failed, they say succeeded (or vice versa)
     MISSING_INTERNAL      - in their report, not in our system  (money we did not record)
     MISSING_EXTERNAL      - in our system, not in their report  (money we think moved)
     DUPLICATE             - matched more than once
4. Persist the result per row with the batch id. Never mutate a prior batch.
5. Auto-resolve only the safe classes (e.g. STATUS_MISMATCH where the provider is later and authoritative,
   applied through the normal guarded transition and ledger path - never a direct balance edit).
6. Everything else goes to an exception queue with an owner and an SLA.
```

## Exception handling

| Class | Likely cause | Action |
| --- | --- | --- |
| MISSING_INTERNAL | Webhook lost, request timed out after the provider committed | Fetch from the provider API, create the local record through the normal flow |
| MISSING_EXTERNAL | Our record created but the call never reached them, or they failed silently | Query the provider; if truly absent, fail the local record and release holds |
| AMOUNT_MISMATCH | Partial capture, FX, fee netting, or a bug | Never auto-adjust. Investigate; correct via the audited adjustment path |
| STATUS_MISMATCH | Race between webhook and poll; stale local state | Apply the provider's terminal state via the guarded transition |
| DUPLICATE | Double submission on either side | Determine which is real; reverse the other with a compensating transaction |
| Stuck PROCESSING beyond SLA | Unknown outcome never resolved | Query the provider; escalate if still unknown |

## Rules

1. **Reconcile daily at minimum**; high-volume platforms reconcile continuously via API polling plus a daily file.
2. **Store the raw provider report** immutably with its batch id — you will need to re-run the matcher after fixing it.
3. **Reconciliation never edits balances directly.** It creates transactions and adjustments through the normal, audited paths.
4. **Every exception has an owner, a state and an age.** Ageing exceptions must alert.
5. **Track and alert on the unmatched value**, not just the count: 3 unmatched rows worth 2,000,000 is a bigger deal than 300 worth 30.
6. **Timezone and cutoff must match the provider's** definition of a day, or every batch will show artificial mismatches.
7. **Idempotent ingestion**: re-importing the same report must not duplicate rows (unique on `(provider, batch_id, row_ref)`).
8. **Reconcile fees too**, not just principal — fee drift is a slow, silent loss.
9. **Report the position**: total matched/unmatched by count and value, per provider, per day, with a trend.

## Metrics to expose
- Match rate (%) and unmatched value, per provider, per day
- Age of the oldest open exception
- Count of transactions stuck in `PROCESSING`/`UNKNOWN` beyond SLA
- Internal drift (ledger vs balance) — must be zero
- Clearing and suspense account balances over time — must trend to zero

## Common mistakes
- Reconciling counts but not amounts.
- Auto-correcting balances to make the report clean, hiding a real bug and destroying evidence.
- Matching only on amount+date, producing false matches between two identical transactions.
- Ignoring fees and FX, so every row "mismatches" and the report is abandoned.
- Reconciliation implemented as a spreadsheet process with no code, no history and no alerting.
- No reconciliation for payouts — only for collections.
- Timezone mismatch making every cutoff-boundary transaction look unmatched.
- Exceptions logged and never worked, so the queue grows until it is meaningless.

## Review checklist
- [ ] All three reconciliations exist (internal, provider, bank)
- [ ] Raw reports stored immutably; ingestion idempotent
- [ ] Matching keyed on references, with fuzzy matches flagged for review
- [ ] Every difference classified and persisted
- [ ] Corrections flow through normal audited paths, never direct edits
- [ ] Exceptions have owners, states, ages and SLA alerts
- [ ] Unmatched value tracked and alerted, not only counts
- [ ] Fees and FX reconciled
- [ ] Timezone/cutoff aligned with the provider
- [ ] Stuck PROCESSING/UNKNOWN transactions surfaced and resolved
