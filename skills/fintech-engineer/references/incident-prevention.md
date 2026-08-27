# Incident Prevention

## Purpose
Design so that the most expensive fintech incidents are impossible or self-limiting, rather than merely unlikely.

## The incidents that actually happen
Ranked by how often they occur and how much they cost:

1. **Duplicate money movement** — a retry, a webhook redelivery, a double-tap, a job re-run.
2. **Balance drift** — a path that changes a balance without a ledger entry.
3. **Race-condition overdraft** — check-then-debit under concurrency.
4. **Broken authorization** — one endpoint missing an ownership check.
5. **Unknown-outcome mishandling** — a timeout treated as a failure, funds released, provider actually paid.
6. **Silent job death** — settlement or reconciliation stops running and nobody notices for days.
7. **Wrong financial formula** — a fee or commission changed without versioning, corrupting historical reports.
8. **Migration data loss** — an in-place type change or a cascade delete.
9. **Provider change** — an API version, a status value or a webhook shape changes unannounced.
10. **Secret leak** — a key in a log, a repo, or a client bundle.

## Structural prevention (make it impossible, not unlikely)

| Risk | Structural control |
| --- | --- |
| Duplicate movement | Unique constraint on the business key; idempotency table in the same transaction |
| Balance drift | Single service method for balance mutation; DB permission preventing direct updates; continuous reconciliation with a zero-tolerance alert |
| Overdraft | `CHECK (balance >= 0)` plus atomic conditional updates |
| Broken authorization | Repository with no unscoped finder; centralized policy layer; generated authorization matrix test |
| Unknown outcome | A first-class `UNKNOWN` state that only reconciliation can resolve |
| Silent job death | Absence alerting on every scheduled financial job |
| Formula change | Versioned, effective-dated rules; golden tests pinning historical outputs |
| Migration loss | Expand/contract only; no `DROP`/`DELETE` on money tables in migrations; mandatory pre-migration backup |
| Provider change | Pinned API versions; contract tests; alert on unrecognized status values |
| Secret leak | Secret scanning in CI; central log redaction; startup validation with no fallbacks |

Prefer a control that fails closed at the database or the type level over a control that depends on every future developer remembering.

## Design habits that prevent incidents
- **Make illegal states unrepresentable**: a `Money` type that cannot be added across currencies; a status enum that cannot hold a typo; a repository that cannot return another tenant's row.
- **Prefer explicit over implicit**: no magic ORM hooks, no ambient defaults for financial behaviour.
- **One path for each operation.** If money can be credited from four places, at least one of them is wrong.
- **Every new money path gets the full checklist** — no "this one is simple".
- **Add the alert with the feature**, not after the first incident.
- **Write the reconciliation before the feature ships**, not after the first discrepancy.

## Pre-mortem (do this for CRITICAL changes)
Ask, before building: *it is three months from now and this feature has lost money. What happened?* Write the three most plausible answers and design each one out. It takes ten minutes and it works.

## Guardrails worth having
- Maximum transaction amount enforced in code and in the database.
- Daily platform-wide payout ceiling with an automatic halt and an alert.
- Anomaly detection on total credited/debited value per hour versus baseline.
- Automatic pause of a campaign whose spend rate exceeds expectation.
- Circuit breaker on a provider whose error rate spikes.
- Alert on any manual database write to a financial table.

These convert a catastrophic incident into a small, contained one.

## Common mistakes
- Relying on code review and discipline for invariants the database could enforce.
- Adding monitoring after the first incident rather than with the feature.
- No ceiling anywhere, so a bug can pay out unbounded amounts before anyone notices.
- Treating reconciliation as a finance task rather than an engineering deliverable.
- Assuming a provider's behaviour is stable and untested.
- Reasoning "this can't happen twice" without a constraint that makes it so.

## Review checklist
- [ ] Every invariant enforced structurally (DB constraint, type, scoped repository)
- [ ] One path per money operation
- [ ] Unknown-outcome state exists and is resolvable
- [ ] Absence alerting on every financial job
- [ ] Reconciliation shipped with the feature
- [ ] Rules versioned; golden tests pin historical outputs
- [ ] Ceilings, kill switches and anomaly alerts in place
- [ ] Pre-mortem performed for CRITICAL changes
