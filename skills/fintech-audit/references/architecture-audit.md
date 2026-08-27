# Architecture Audit

## Purpose
Assess whether the system's structure makes financial correctness achievable — or whether it fights against it.

## What to examine
Entry points, layering, service boundaries, data ownership, consistency model, shared code, and the paths that bypass all of it.

## The questions

**Ownership**
- Which component owns wallet balances? Which owns the ledger? Is it exactly one each?
- How many distinct code paths can mutate a balance? List them all — services, jobs, admin controllers, scripts, migrations.
- Is the money calculation logic (fees, commission, cashback) in one module, or duplicated?

**Boundaries**
- Do controllers contain business logic? Does the domain layer perform I/O?
- Are there ORM hooks or triggers with side effects that are invisible at the call site?
- Can a repository return an object the caller is not authorized to see?

**Consistency**
- For each money flow: is it strongly consistent, eventually consistent with a reconciler, or a saga with compensations? Is that choice deliberate and documented anywhere?
- Are events published before or after commit?
- Is there any cross-service or cross-database operation assumed to be atomic?

**Failure design**
- Does an `UNKNOWN` outcome state exist, or does everything collapse to success/failure?
- Is there a compensating action for every step of every multi-step money flow?
- What happens if the process dies between step 2 and step 3 of each flow?

**Scale and change**
- Where will this break at 10× volume? (Locks, single-writer tables, unindexed queries, synchronous provider calls in the request path.)
- How hard is it to add a second payment provider? A second currency? A second tenant?

## Findings this audit typically produces

| Pattern | Severity | Why |
| --- | --- | --- |
| Balance mutated from 4+ places with different logic | CRITICAL | Guaranteed drift |
| Fee formula duplicated in service, job and report | HIGH | Numbers will disagree |
| Events published before commit | HIGH | Consumers act on rolled-back state |
| Provider call inside a DB transaction | HIGH | Lock held across the network; outages become total |
| No UNKNOWN state in the transaction model | HIGH | Timeouts get guessed |
| Saga with a missing compensation | HIGH | Stuck money on failure |
| Business logic in ORM lifecycle hooks | MEDIUM | Bypassed by bulk operations |
| Repository exposes unscoped finders | MEDIUM | Enables IDOR at every call site |
| Two ORMs / two HTTP clients / two money types | MEDIUM | Divergent behaviour |
| No shared money type; primitives everywhere | MEDIUM | Precision and currency bugs |
| Microservices with no reconciliation between them | HIGH | Divergence undetected |

## How to gather evidence
```bash
# every path that writes a balance
grep -rniE "balance|available_minor|held_minor" --include=*.{ts,js,java,py,go} src/ | grep -iE "update|save|set|increment|decrement"
# transaction boundaries and what is inside them
grep -rniE "@Transactional|beginTransaction|db\.transaction|BEGIN;" -A 25 src/ | grep -iE "http|axios|fetch|client\.|rest|publish"
# event publication vs commit
grep -rniE "publish|emit|send\(" -B 10 src/ | grep -iE "commit|transaction"
# duplicated formulas
grep -rniE "0\.025|2\.5|percent|bps|commission|fee.*rate" src/ | sort | uniq -c | sort -rn | head -30
```

## Rules
1. Count balance-mutation paths explicitly and list them; "several" is not a finding, four named files is.
2. Read the migration files, not just the entities — the real constraints live there.
3. Check jobs and admin controllers, not just the API — they are where the bypasses are.
4. Assess the consistency model per flow, not for the system as a whole.
5. Do not recommend a rewrite. Recommend the smallest structural change that removes the class of defect.
6. Distinguish "risky architecture" (ARCHITECTURAL RISK) from "currently broken" (CONFIRMED BUG).

## Common mistakes
- Recommending microservices, DDD or event sourcing as a finding. Architecture preferences are not audit findings.
- Missing the admin/job path that bypasses the service layer.
- Reading the ORM entity and assuming the database matches it.
- Declaring a monolith a problem.
- Confusing "not how I would build it" with "will lose money".

## Checklist
- [ ] Every balance/ledger write path enumerated by file and line
- [ ] Single ownership of each financial fact confirmed or refuted
- [ ] Money calculation duplication identified
- [ ] Transaction boundaries inspected for network I/O
- [ ] Event publication verified as post-commit
- [ ] Consistency model named per flow; compensations checked
- [ ] UNKNOWN outcome state present or reported missing
- [ ] Bypass paths (jobs, admin, scripts, migrations) examined
- [ ] Scale limits identified with the specific bottleneck named
