# Deployment

## Purpose
Get a change into production without interrupting money movement, and be able to undo it quickly if it is wrong.

## Principles
- During a rollout, **two versions run simultaneously**. Every change must be safe in that state.
- Rollback is a first-class feature, not a fallback plan. Rolling *forward* under pressure is how small incidents become large ones.
- Financial systems need a defined position on "what happens to in-flight transactions during a deploy".

## Rules

1. **Backward and forward compatible by default.** New code reads old data; old code tolerates new data.
2. **Separate schema and code releases.** Additive schema first; removals last, after the code that used them is fully retired. -> `database-migrations.md`
3. **Feature flags for behavioural change**, especially anything touching money. The flag must be checked server-side and be flippable without a deploy.
4. **Progressive rollout**: canary → small percentage → full, watching money metrics (success rate and value, not just error rate) at each stage.
5. **Kill switch** for new money paths, so a bad flow can be stopped in seconds without a rollback.
6. **Graceful shutdown**: stop accepting new work, finish in-flight requests, complete or safely abandon jobs, close connections. A `SIGKILL` mid-transaction must leave a recoverable state — verify it does.
7. **Zero-downtime for money endpoints**: rolling deploy with health checks and connection draining. If a maintenance window is genuinely needed, announce it and reject cleanly with a maintenance response rather than timing out.
8. **Configuration is validated at startup** — missing secrets, wrong provider mode, or an unreachable dependency should fail fast and loudly, not serve traffic in a broken state.
9. **Immutable artifacts**: the same build promoted through environments, with configuration injected — never rebuilt per environment.
10. **Deploy during business hours** with people available, not at midnight before a weekend. Money incidents need humans awake.
11. **Post-deploy verification is part of the deploy**: watch the money dashboards for a defined window, run a synthetic transaction, confirm reconciliation is unaffected.

## Rollback readiness
Before deploying, know the answers:
- Can the previous version run against the current schema? (If not, it is not a rollback — it is a data migration under pressure.)
- What happens to records created by the new version if you roll back? (New enum values, new columns, new statuses.)
- How long does a rollback take? Has it been done?
- Is there a data fix required as part of the rollback, and is it written?

**If a change cannot be rolled back, say so explicitly before shipping it** and get agreement.

## In-flight transactions during deploy
Define and implement:
- Requests already accepted must complete or fail cleanly — never be lost silently.
- Jobs interrupted mid-run must resume, not restart from zero.
- Queue consumers stopped mid-message must not ack before completing.
- Provider callbacks arriving during the restart must be retried by the provider (return non-2xx) or buffered.

## Environments
- **Sandbox/staging must mirror production** in schema, provider mode and configuration shape — differences here are where deploy incidents come from.
- Production data never flows to non-production. Use synthetic data. -> `pii-protection.md`
- Provider credentials strictly separated; assert the mode at startup and display it in dashboards.

## Common mistakes
- Migration and dependent code in the same release, breaking the old pods during the rollout.
- Removing an API field while old mobile versions still read it.
- A feature flag checked only in the frontend.
- No graceful shutdown, so a rolling deploy kills in-flight payouts.
- Rollback plan that assumes the schema is unchanged when it is not.
- Deploying to 100% immediately and discovering the problem from customers.
- Health check that returns 200 while the database connection is broken.
- Configuration drift between staging and production, so the change is untested in the shape it actually ships.
- Deploying on Friday evening.

## Review checklist
- [ ] Compatible with both the previous and the new version running together
- [ ] Schema and code releases separated in the right order
- [ ] Feature flag / kill switch present and server-side
- [ ] Progressive rollout with money metrics watched at each stage
- [ ] Graceful shutdown verified for requests, jobs and consumers
- [ ] Startup validates configuration and provider mode
- [ ] Rollback path known, tested, and its data implications understood
- [ ] Post-deploy verification defined (synthetic transaction + dashboards)
- [ ] Deploy timing appropriate and staffed
