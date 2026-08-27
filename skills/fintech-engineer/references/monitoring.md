# Monitoring and Alerting

## Purpose
Detect financial and technical problems while they are still small, and page a human when — and only when — a human is needed.

## Principles
- **Alert on symptoms your users feel and on money that is wrong**, not on every anomaly.
- The absence of an expected event is as important as the presence of an error.
- An alert nobody acts on trains everyone to ignore alerts. Delete it or fix it.
- Every alert needs an owner, a runbook and a clear "what do I do now".

## What to monitor in a fintech system

### Money health (the ones that matter most)
| Signal | Alert when |
| --- | --- |
| Payment success rate per provider | Drops >10 percentage points vs the trailing baseline for 5 min |
| Payout success rate | Same |
| Transactions stuck in PENDING/PROCESSING past SLA | Count > 0 for high value, or > threshold |
| Ledger vs balance drift | **Any** non-zero value — page immediately |
| Unmatched reconciliation value | Above a currency-denominated threshold, or ageing beyond SLA |
| Clearing / suspense balance | Above threshold or not trending to zero |
| Webhook processing backlog / failure rate | Backlog > N or failure rate > 1% |
| Settlement job completion | **Did not run** by the expected time |
| Cashback/promo budget burn rate | Anomalous spike (farming) |
| Refund and chargeback rate | Above the historical band |

### Technical health
Error rate by endpoint, p95/p99 latency on money paths, DB connection pool saturation, lock wait time and deadlock count, queue depth and DLQ size, cache hit rate, external provider latency and error codes, job success/failure, disk and memory.

### Security
Failed login rate, OTP failure and resend spikes, authorization denials by endpoint, rate-limit breaches, new-device logins at volume, admin action volume out of hours, signature verification failures.

## Rules

1. **Instrument money by count and by value.** A 1% failure rate on the highest-value transactions is not a 1% problem.
2. **Alert on absence**: "no settlements today", "no webhooks in 15 minutes", "reconciliation job did not complete".
3. **Symptom-based alerts page; cause-based alerts inform.** Page on "payouts failing", not on "provider p99 latency up".
4. **Every alert links to a runbook** with the first three diagnostic steps and the escalation path.
5. **Severity tiers**: page (money at risk, customer-impacting), ticket (needs action today), dashboard-only (trend).
6. **Baselines, not fixed thresholds**, wherever traffic varies by hour and by day. A fixed "10 failures per minute" is meaningless at 3am and useless at noon.
7. **Deduplicate and group** so one provider outage produces one page, not four hundred.
8. **Test your alerts.** An alert that has never fired is an alert you do not know works.
9. **Dashboards per audience**: an executive money dashboard, an on-call service dashboard, a per-provider dashboard.
10. **Review alert quality monthly**: what paged, what mattered, what was noise.

## Implementation guidance

```ts
// counters carry status and provider, values are minor units
metrics.increment('payment.completed', 1, { provider, status, currency });
metrics.increment('payment.value_minor', Number(amountMinor), { provider, status, currency });
metrics.histogram('payment.duration_ms', durationMs, { provider, flow: 'collect' });
metrics.gauge('reconciliation.unmatched_value_minor', unmatchedMinor, { provider, currency });
metrics.gauge('ledger.drift_minor', driftMinor, { currency });
```
Keep label cardinality low: provider, status, currency, flow — never user id or transaction id.

Example alert rules (Prometheus-style pseudocode):
```yaml
- alert: PayoutSuccessRateDrop
  expr: |
    (sum(rate(payout_completed{status="SUCCEEDED"}[10m])) by (provider)
     / sum(rate(payout_completed[10m])) by (provider)) < 0.85
  for: 5m
  severity: page
  runbook: https://.../runbooks/payout-success-drop

- alert: LedgerDrift
  expr: abs(ledger_drift_minor) > 0
  for: 1m
  severity: page

- alert: SettlementJobMissing
  expr: time() - settlement_job_last_success_timestamp > 90000   # >25h
  severity: page
```

## Common mistakes
- Monitoring uptime and HTTP 5xx only, while payments fail with a 200 and a `status: failed` body.
- Threshold alerts that fire nightly and are permanently muted.
- No alert for a job that silently stopped running.
- Drift alerts with a tolerance ("ignore under 100") — the tolerance is the loss.
- Per-transaction alerting flooding the channel during a provider incident.
- Dashboards built for demos rather than for diagnosis.
- Alerting on a metric that stops being emitted when the service dies (use absence alerts too).
- No on-call ownership: the alert fires into a channel nobody watches.

## Review checklist
- [ ] Money metrics by count and value, per provider and status
- [ ] Drift, reconciliation, stuck-transaction and webhook-backlog metrics exposed
- [ ] Absence alerts for scheduled financial jobs
- [ ] Alerts symptom-based, deduplicated and severity-tiered
- [ ] Every page-level alert has a runbook and an owner
- [ ] Baselines used where traffic is cyclical
- [ ] Label cardinality controlled
- [ ] Alerts tested; noisy alerts pruned
