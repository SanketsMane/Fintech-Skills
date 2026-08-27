# Observability, Error Handling and Audit-Trail Audit

## Purpose
Determine whether the team could detect, diagnose and prove what happened to money. Covers audit categories P (error handling) and Q (observability and audit trail).

## The question that matters
**If money went missing an hour ago, how long would it take to notice, and could you reconstruct exactly what happened?** If the answer is "a customer would tell us" and "partly", those are the findings.

## 1. Error handling
```bash
grep -rniE "catch\s*\([^)]*\)\s*\{\s*\}" src/                       # empty catches
grep -rniE "catch" src/ -A 3 | grep -iE "console\.(log|error)|logger\.(debug|info)" | head -30
grep -rniE "throw new Error\(" src/ | wc -l                          # untyped errors
grep -rniE "res\.(status\(500\)|json\(.*err)" src/
```
Check:
- Empty or log-and-continue catches on money paths (**CRITICAL/HIGH** — failures are swallowed).
- Is there a typed error taxonomy with retryability, or generic `Error` everywhere?
- Is every failure mapped to a meaningful status code, or does everything become 500?
- Are stack traces, SQL or provider payloads returned to clients?
- Is the original cause preserved when errors are wrapped?
- Is a timeout mapped to a definite failure? -> `transaction-audit.md`
- Do user-facing messages state whether money moved? -> `ux-audit.md`

## 2. Logging
```bash
grep -rniE "console\.(log|error)" src/ | wc -l                       # unstructured
grep -rniE "pino|winston|bunyan|logback|structlog|zap|slog" src/ package.json
grep -rniE "redact|sanitize|censor|filter" src/ | head -20
grep -rniE "log.*(req\.body|password|otp|token|card|cvv|account_number|aadhaar)" src/
```
Check:
- Structured logging, or string concatenation?
- Is there a **central redaction layer**, and does it cover headers, bodies, error objects and third-party client logs? Its absence on a fintech codebase is a HIGH finding.
- Sensitive data actually present in logs — grep, and if you have log access, sample real output.
- Correlation id generated at the edge and propagated to every log line, queue message and provider call?
- Are provider requests and responses logged with duration, reference and error code?
- Are rejections logged with reason codes?
- Are business outcomes logged as errors, drowning real alerts?
- Debug logging enabled in production?

## 3. Metrics and alerting
```bash
grep -rniE "prometheus|statsd|datadog|metrics|histogram|counter|gauge" src/ | head -20
grep -rniE "alert|pagerduty|opsgenie|slack.*webhook" config/ infra/ 2>/dev/null | head -20
```
Check for the **financial** signals specifically, not just HTTP metrics:
| Signal | Present? |
| --- | --- |
| Transaction count **and value** by status and provider | |
| Success rate per flow and provider | |
| Stuck PENDING/PROCESSING beyond SLA | |
| Ledger-vs-balance drift | |
| Unmatched reconciliation count and value | |
| Clearing/suspense balances | |
| Webhook received/processed/failed/backlog | |
| Queue depth and DLQ size | |
| Job completion (and **absence** alerting) | |
| Failed authorization attempts | |

The absence of drift and stuck-transaction monitoring is a HIGH finding: it means silent money loss is undetectable.

**Absence alerting** — is there any alert for "the settlement job did not run" or "no webhooks received in 30 minutes"? Most systems lack this, and it is where the most expensive silent failures hide.

## 4. Audit trail
```bash
grep -rniE "audit|activity_log|event_log" src/ migrations/ | head -30
```
Check:
- Does an audit table exist, separate from application logs?
- Are financial and security events recorded: money movement, adjustments, status transitions, refunds, approvals, role changes, KYC decisions, credential changes, admin data access?
- Are **denied** and **failed** attempts recorded, not just successes?
- Actor, target, before/after values, reason, correlation id, IP, outcome?
- Written **in the same transaction** as the change (otherwise it can be missing for a committed change)?
- Append-only, enforced at the database level?
- Indexed for entity and actor queries?
- Retention appropriate, and excluded from log-rotation purges?
- Any sensitive values stored unmasked?

## 5. Traceability end to end
Pick one transaction type and ask: given only a customer's reference id, can you retrieve the API log, the audit record, the ledger entries, the provider request/response and the webhook event? If any link is missing, that is the finding.

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Secrets/PII present in logs | CRITICAL |
| Empty catch on a money path | HIGH |
| No audit trail for financial or admin actions | HIGH |
| Audit written outside the transaction | HIGH |
| No ledger-vs-balance drift monitoring | HIGH |
| No stuck-transaction monitoring | HIGH |
| No absence alerting on financial jobs | HIGH |
| No correlation id propagation | HIGH |
| No log redaction layer | HIGH |
| Stack traces returned to clients | MEDIUM |
| Unstructured logging | MEDIUM |
| Only aggregate HTTP metrics, no money metrics | MEDIUM–HIGH |
| Business outcomes logged as errors | LOW–MEDIUM |

## Rules
1. Judge observability by the diagnostic question, not by the presence of a logging library.
2. Check redaction by reading the configuration and, where possible, sampling real log output.
3. Distinguish "metrics exist" from "alerts exist" from "someone is on call for them".
4. Verify the audit trail is transactional and immutable, not just present.
5. Absence alerting deserves its own finding when missing — it is rarely present and highly valuable.

## Common mistakes
- Confirming a logger exists and calling observability adequate.
- Not checking whether redaction covers nested objects and error payloads.
- Missing that the audit table is mutable or written asynchronously.
- Reporting "add more logging" instead of naming the specific diagnostic gap.
- Overlooking third-party clients whose own logging bypasses redaction.

## Checklist
- [ ] Error taxonomy typed; no empty catches on money paths
- [ ] No internals leaked to clients; causes preserved
- [ ] Structured logging with a central redaction layer covering all surfaces
- [ ] Correlation id generated at the edge and propagated everywhere
- [ ] Financial metrics by count and value present
- [ ] Drift, stuck-transaction, reconciliation and webhook-backlog signals exist
- [ ] Absence alerting on scheduled financial jobs
- [ ] Audit trail present, transactional, append-only, indexed, complete (including denials)
- [ ] End-to-end traceability verified from a single reference id
