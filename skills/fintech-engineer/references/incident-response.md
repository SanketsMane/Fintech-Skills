# Incident Response

## Purpose
When money is already wrong in production, act in the right order: stop the bleeding, quantify, communicate, correct with an audit trail, and prevent recurrence.

## The order of operations

```
1. STOP      Halt the mechanism causing the damage.
2. PRESERVE  Snapshot the evidence before anything changes it.
3. ASSESS    Quantify: how many records, how much money, which customers, since when.
4. COMMUNICATE  Internal stakeholders now; customers per policy.
5. CORRECT   Fix through audited, reversible paths - never ad-hoc SQL.
6. VERIFY    Reconcile. Prove the books balance again.
7. PREVENT   Post-mortem and structural fix.
```

Never start at 5.

## Rules

1. **Stop first.** Disable the feature flag, pause the job, open the circuit breaker, or block the endpoint. A few minutes of unavailability is cheaper than an hour of duplicate payouts.
2. **Preserve evidence before correcting.** Snapshot the affected rows, export the relevant logs, save the provider responses. Corrections destroy the ability to understand what happened.
3. **Never run ad-hoc `UPDATE` on financial tables.** Corrections go through the audited adjustment API with reason codes, actor, approval and ledger entries. If that API does not exist, building it is part of the response.
4. **Quantify before you fix.** Know the exact set of affected records and the exact monetary impact. A fix applied to the wrong set makes it worse.
5. **Every correction is a compensating transaction**, never a mutation of history. -> `reversals.md`
6. **Do not delete or edit anything to make the numbers look right.** The discrepancy is evidence.
7. **Communicate with facts and uncertainty labels**: what is CONFIRMED, what is ASSUMED, what is still UNKNOWN. Do not guess at customer impact.
8. **Assign one incident lead.** Parallel uncoordinated fixes cause secondary incidents.
9. **Timeline as you go** — you will not reconstruct it accurately afterwards.
10. **Post-mortem is blameless and structural**: what control was missing, not who typed it.

## Assessment queries to have ready

```sql
-- scope: how many, how much, since when
SELECT date_trunc('hour', created_at) AS hour, count(*), sum(amount_minor), currency
  FROM transactions
 WHERE created_at >= $since AND type = $type AND status = $status
 GROUP BY 1, 4 ORDER BY 1;

-- duplicates by business key
SELECT idempotency_key, count(*), sum(amount_minor)
  FROM payouts GROUP BY 1 HAVING count(*) > 1;

-- drift: stored balance vs ledger
-- (see balance-integrity.md for the full query)

-- affected customers
SELECT DISTINCT user_id FROM transactions WHERE id = ANY($affected_ids);
```

## Correction patterns

| Situation | Correct action |
| --- | --- |
| Duplicate credit | Compensating debit per duplicate, linked to the original, reason `DUPLICATE_CREDIT`. If already spent, create a receivable. -> `reversals.md` |
| Missing credit | Credit via the normal path with the original reference, idempotency key derived from the source event |
| Wrong amount | Adjust by the difference with a compensating entry, not by editing the original |
| Wrong recipient | Reverse from the wrong recipient (if possible), credit the right one, both audited; escalate if funds have left |
| Stuck in PROCESSING | Query the provider, apply the true terminal state through the guarded transition |
| Balance drift | Find the missing/extra ledger entries. **Never overwrite the balance to match.** |
| Money left the platform incorrectly | Recovery is a business/legal process; engineering records the receivable accurately |

## Communication template

```
INCIDENT <id> - <one line>
Status:     INVESTIGATING | IDENTIFIED | MITIGATED | RESOLVED
Started:    <UTC>            Detected: <UTC>        Mitigated: <UTC>
Impact:     <N> customers, <amount + currency>, <flows affected>   [CONFIRMED/ESTIMATED]
Cause:      <what, in one sentence>                                 [CONFIRMED/ASSUMED]
Actions:    <what has been done>
Next:       <what happens next, by whom, by when>
Unknowns:   <what is not yet established>
```

## Post-mortem contents
- Timeline with detection and mitigation times
- Root cause and the **contributing controls that were absent**
- Total financial impact and its resolution
- What detected it (and why it was not detected sooner)
- Structural fixes with owners and dates -> `incident-prevention.md`
- Test added to make this specific failure impossible to reintroduce

## Common mistakes
- Fixing before quantifying, so the true scope is never known.
- Manual SQL corrections with no audit trail — often creating a second, harder incident.
- Overwriting balances to clear a drift alert, destroying the evidence.
- Announcing a cause before it is confirmed.
- Multiple engineers correcting simultaneously.
- Closing the incident without the structural fix, guaranteeing recurrence.
- No timeline, so the post-mortem is guesswork.
- Treating an unresolved `UNKNOWN` transaction as resolved because the alert was noisy.

## Review checklist
- [ ] Mechanism stopped before correction began
- [ ] Evidence preserved (rows, logs, provider responses)
- [ ] Impact quantified precisely and labelled CONFIRMED/ESTIMATED
- [ ] Corrections through audited, reversible paths with reason codes
- [ ] No history mutated; no balances overwritten
- [ ] Reconciliation re-run and clean
- [ ] Timeline recorded; single incident lead
- [ ] Post-mortem with structural fixes, owners and a regression test
