# Audit Logs

## Purpose
Maintain an immutable, queryable record of who did what to money and to accounts — sufficient to reconstruct any event months later, for support, dispute, investigation and regulators.

## Audit log vs application log
| | Audit log | Application log |
| --- | --- | --- |
| Purpose | Accountability | Debugging |
| Content | Business events with actors | Technical detail |
| Mutability | Immutable | Rotatable |
| Retention | Years (per policy) | Days/weeks |
| Storage | Durable, access-controlled, often a database table | Log aggregator |
| Sampling | Never | Acceptable |

Never conflate them. A `console.log` is not an audit trail.

## Rules

1. **Audit every financial and security-relevant event**: money movement, balance adjustment, status transition, refund, payout approval, limit change, role/permission change, KYC decision, credential change, admin data access, configuration change, and every action taken *on behalf of* a user.
2. **Record, at minimum**: event type, timestamp (UTC, with timezone), actor (user id, or `SYSTEM`/job name), actor type, on-behalf-of, target entity type and id, before value, after value, reason code, correlation/request id, IP, user agent, and outcome.
3. **Append-only.** No updates, no deletes. Enforce with database permissions and/or a trigger; consider hash chaining for tamper evidence.
4. **Write in the same transaction as the change** for financial events, so an audit record cannot be missing for a committed change.
5. **Never store secrets or full sensitive values** in audit records; store masked values and references. Before/after for a bank account is `••••4321 → ••••9876`.
6. **Correlate**: the same request id ties the API log, the audit record, the ledger entries and the provider call together.
7. **Queryable by entity and by actor**, with an index for both — an audit log you cannot search is decorative.
8. **Retention per policy** (typically years for financial records), with archival rather than deletion.
9. **Admin and support actions get extra fields**: the reason, the ticket reference, and the approver where dual control applies.
10. **Alert on anomalies in the audit stream itself**: bulk exports, permission escalations, out-of-hours admin credits, repeated failed authorization.

## Schema

```sql
CREATE TABLE audit_events (
  id             BIGSERIAL PRIMARY KEY,
  occurred_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  event_type     TEXT NOT NULL,                -- WALLET_CREDITED, PAYOUT_APPROVED, ROLE_GRANTED
  actor_type     TEXT NOT NULL,                -- USER | ADMIN | SYSTEM | PROVIDER
  actor_id       TEXT,
  on_behalf_of   TEXT,                         -- support acting for a user
  entity_type    TEXT NOT NULL,
  entity_id      TEXT NOT NULL,
  before_value   JSONB,
  after_value    JSONB,
  reason_code    TEXT,
  reason_note    TEXT,
  correlation_id TEXT NOT NULL,
  ip_address     INET,
  user_agent     TEXT,
  outcome        TEXT NOT NULL,                -- SUCCESS | DENIED | FAILED
  prev_hash      TEXT,                         -- optional tamper-evident chain
  row_hash       TEXT
);
CREATE INDEX ix_audit_entity ON audit_events (entity_type, entity_id, occurred_at DESC);
CREATE INDEX ix_audit_actor  ON audit_events (actor_id, occurred_at DESC);
CREATE INDEX ix_audit_type   ON audit_events (event_type, occurred_at DESC);
```

Hash chaining (optional, valuable for high-trust environments):
```
row_hash = SHA256(prev_hash || occurred_at || event_type || actor_id || entity_id || before || after)
```
A verification job re-computes the chain and alerts on any break.

## Common mistakes
- Audit written after commit, in a different transaction, and lost on crash.
- Only successes logged — denied and failed attempts are the interesting ones for security.
- No actor for system-initiated changes, so a job's effects are unattributable.
- Storing the whole request body, including tokens and PII.
- Audit stored in the same mutable table as the entity ("last_modified_by"), losing history.
- No before value, so "what changed" is unanswerable.
- Log entries with a local-timezone timestamp and no offset.
- Audit table with no indexes, so an investigation query times out.
- Deleting audit rows during a data-retention cleanup that was written for application logs.

## Review checklist
- [ ] All financial and security events audited, including denials
- [ ] Actor, target, before/after, reason, correlation id captured
- [ ] Written in the same transaction as the change
- [ ] Append-only enforced at the database level
- [ ] Masked values only; no secrets or full sensitive data
- [ ] Indexed for entity and actor queries
- [ ] Retention/archival per policy, separate from application log rotation
- [ ] Support/admin actions carry reason and approver
- [ ] Anomaly alerting on the audit stream
