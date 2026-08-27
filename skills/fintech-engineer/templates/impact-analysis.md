# Impact Analysis — <change name>

> Fill this before implementing any HIGH or CRITICAL change.
> Reference: `../references/impact-analysis.md`

**Change:** <one sentence>
**Risk class:** LOW / MEDIUM / HIGH / CRITICAL
**Money movement:** <does this move, hold, calculate or report money? how?>
**Author / date:**

---

## 1. Dependencies

| Question | Answer |
| --- | --- |
| What calls this code? | <files, routes, jobs, consumers, admin tools, scripts, tests> |
| What does this code call? | <services, DB, provider, cache, queue> |
| What data does it write? | <tables/columns; mark financial ones> |
| What reads that data afterwards? | <reports, statements, reconciliation, exports, other services> |

## 2. Contract and client impact

| Surface | Change | Breaking? | Mitigation |
| --- | --- | --- | --- |
| REST/GraphQL API | | | |
| Web frontend | | | |
| Mobile (oldest live version) | | | |
| Partner/third-party integrations | | | |
| Background jobs | | | |
| Reports / exports / statements | | | |
| Admin tooling | | | |

## 3. Failure matrix

| Scenario | Current behaviour | Required behaviour | Detection | Recovery |
| --- | --- | --- | --- | --- |
| Provider times out (outcome unknown) | | | | |
| Provider errors after charging | | | | |
| Provider succeeds, our DB write fails | | | | |
| Our DB commits, provider call fails | | | | |
| Client retries the request | | | | |
| Two identical requests in parallel | | | | |
| Consumer receives the event twice | | | | |
| Process crashes mid-flow | | | | |
| Partial failure in a batch | | | | |
| Webhook arrives before our record exists | | | | |
| Webhook arrives out of order | | | | |

> No row may be left as "unknown". An unknown row is a blocker.

## 4. Concurrency and idempotency

- **Runs twice:** <exactly what is written twice; what prevents it>
- **Idempotency key:** <source, scope, uniqueness constraint>
- **Concurrent on the same entity:** <interleaving traced; what makes it safe>
- **Lock / guard strategy:** <conditional update / FOR UPDATE / version / constraint>

## 5. Data

- **Schema changes:** <expand/contract steps>
- **Backfill:** <batching, verification queries, resumability>
- **Constraints added/changed:**
- **Rollback for data written by the new version:**

## 6. Security

- **Actors and permissions:** <who may call this, checked where>
- **New attack surface:**
- **Sensitive data touched:**

## 7. Testing

| Case | Test | Status |
| --- | --- | --- |
| Happy path | | |
| Unauthorized / cross-user | | |
| Duplicate (sequential + concurrent) | | |
| Provider timeout / failure | | |
| Rollback on mid-transaction failure | | |
| Boundary and precision | | |
| Limits / insufficient balance | | |

## 8. Rollout

- **Deploy order:**
- **Feature flag / kill switch:**
- **Rollback plan:**
- **Monitoring and alerts added:**

## 9. Open questions

| Question | Label | Owner | Blocking? |
| --- | --- | --- | --- |
| | CONFIRMED / ASSUMED / UNKNOWN | | |
