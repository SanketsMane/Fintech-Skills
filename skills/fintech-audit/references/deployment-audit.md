# Deployment and Production Readiness Audit

## Purpose
Assess whether changes can reach production safely, be rolled back, and whether the system is genuinely ready to handle real money. Covers audit categories W (deployment) and Z (production readiness rollup).

## Scope note
Much of this needs infrastructure access. State clearly what you could inspect (repo config, CI files, Dockerfiles, IaC) and what you could not (live environment, secrets manager, network policy, actual alert routing).

## 1. Configuration and secrets
```bash
ls -a | grep -E "^\.env"                                   # .env in the repo?
grep -rniE "process\.env|System\.getenv|os\.environ" src/ | wc -l
grep -rniE "\?\?\s*['\"]|\|\|\s*['\"]|getOrDefault" src/ | grep -iE "key|secret|url|token" | head -20
```
- Are secrets injected at runtime from a managed store, or committed/baked into images?
- Is required configuration **validated at startup** with a hard failure, or does a missing value silently fall back to a default? A fallback default for a provider key or a signing secret is CRITICAL.
- Are sandbox and production provider modes separated, and is the active mode asserted and logged?
- Is configuration drift between staging and production likely? (Different shapes mean the change is untested as it ships.)

## 2. Migrations and deploy order
- Do migrations run automatically on deploy? Before or after the new code starts?
- Is the schema change compatible with the **currently deployed** code during a rolling release?
- Are there destructive migrations (`DROP`, `RENAME`, type change) shipped alongside the code that stops using the old shape? -> `database-audit.md`
- Is a backup taken before migrations that touch money?

## 3. Rollback
- Can the previous version run against the current schema? If not, there is no rollback — only a forward fix under pressure. That is a HIGH finding for a fintech system.
- Are there feature flags/kill switches for new money paths, enforced server-side?
- What happens to records created by the new version if you roll back (new statuses, new columns)?
- Has a rollback ever been performed?

## 4. Release process
- Progressive rollout (canary/percentage), or all-at-once?
- Are money metrics watched during rollout, or only error rates?
- Health checks: do they verify dependencies, or only that the process is alive?
- Graceful shutdown: are in-flight requests, jobs and queue messages handled on `SIGTERM`?
- Are deploys performed with people available?

```bash
grep -rniE "SIGTERM|gracefulShutdown|preStop|terminationGracePeriod" src/ k8s/ infra/ 2>/dev/null
grep -rniE "readinessProbe|livenessProbe|healthcheck" k8s/ docker-compose*.yml Dockerfile 2>/dev/null
```

## 5. Environment separation
- Is production data used in non-production environments? (A privacy finding. -> `privacy-audit.md`)
- Can a developer machine reach production data or production provider credentials?
- Are production provider keys ever present outside production?

## 6. Production readiness rollup (category Z)
Assess against the engineering gate and report which items the codebase does not meet. -> `../../fintech-engineer/references/production-readiness.md`

Summarize as a table the team can act on:

| Area | Status | Gap |
| --- | --- | --- |
| Financial correctness | ✗ | Float money in the payout service (F-004) |
| Concurrency safety | ✗ | Read-modify-write on balance (F-001) |
| Idempotency | ✗ | Absent on transfers (F-006) |
| Authorization | ✗ | IDOR on 4 endpoints (F-002) |
| Failure handling | ✗ | Timeout treated as failure (F-003) |
| Observability | ✗ | No drift or stuck-transaction monitoring (F-011) |
| Audit trail | ✗ | No audit records for adjustments (F-012) |
| Testing | ✗ | No concurrency or authorization tests (F-015) |
| Migrations | ✓ | Expand/contract used consistently |
| Rollback | ✗ | No down migrations; previous version incompatible (F-018) |
| Reconciliation | ✗ | Absent for payouts (F-009) |

Then state the verdict plainly: **ready / not ready / ready with named conditions**. Do not soften it.

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Production secrets committed or baked into an image | CRITICAL |
| Insecure fallback default for a key/secret | CRITICAL |
| Production data in non-production environments | HIGH |
| No rollback path for a money-path release | HIGH |
| Destructive migration shipped with dependent code | HIGH |
| No kill switch on a new money path | MEDIUM–HIGH |
| No graceful shutdown | MEDIUM–HIGH |
| Health check that does not verify dependencies | MEDIUM |
| No progressive rollout | MEDIUM |
| Staging/production configuration drift | MEDIUM |

## Rules
1. State what you could and could not inspect. Do not infer infrastructure behaviour from application code.
2. Assess rollback concretely: name the specific migration or data change that blocks it.
3. Report the readiness verdict without hedging — that is the question the report exists to answer.
4. Do not report deployment-tooling preferences (Kubernetes vs ECS) as findings.

## Common mistakes
- Assuming a CI file describes what actually happens in production.
- Reporting "no CI/CD" when the pipeline lives outside the repo — ask, or mark unverified.
- Missing an insecure fallback default because it looks like ordinary defensive code.
- Giving a vague readiness verdict when the audit found CRITICAL money-loss paths.

## Checklist
- [ ] Secret handling and startup validation verified; no insecure defaults
- [ ] Provider mode separation asserted
- [ ] Migration timing and rolling-deploy compatibility assessed
- [ ] Rollback path verified concretely; blockers named
- [ ] Kill switches / feature flags for money paths
- [ ] Graceful shutdown and health checks reviewed
- [ ] Environment separation and non-production data handling checked
- [ ] Readiness rollup table produced with a plain verdict
- [ ] Access limitations stated
