# Audit Methodology

## Purpose
How to conduct a fintech audit that produces findings a team can act on, and that they can trust.

## The order of work
```
0. SCOPE      Agree what is in and out, and what access exists.
1. MAP        Architecture, money flow, trust boundaries, data, dependencies.
2. HYPOTHESIZE Where would this system most plausibly be wrong?
3. VERIFY     Read the code that proves or disproves each hypothesis.
4. CLASSIFY   Confirmed / likely / vulnerability / missing protection / risk / improvement.
5. RATE       Severity by consequence.
6. REPORT     Evidence-backed findings, ordered, with fixes and tests.
```
Never start at step 3 with a file-by-file read. Auditing without a map produces a list of style opinions and misses the money.

## Phase 0 — Scope
State plainly:
- What is being audited (repos, services, branches, commit).
- What is **not** (infrastructure, third-party services, production configuration, mobile binaries).
- What access you have (source only? test environment? logs? database schema? provider dashboards?).
- What you cannot verify as a result.

An audit that hides its blind spots is worse than one that names them.

## Phase 1 — Map (never skip)

**1. Architecture** — services, entry points, runtimes, data stores, queues, jobs, deployment shape.

**2. Money map** — the single most valuable artefact. Draw where value enters, moves, is held, splits and exits:
```
Customer card ──> PSP ──> gateway_clearing ──> user_wallet ──┬──> merchant_wallet ──> settlement ──> bank
                                                             ├──> fee_income
                                                             └──> payout_clearing ──> bank (payout)
```
For each arrow, note: which code performs it, whether it is atomic, whether it is idempotent, and what reconciles it.

**3. Financial boundaries** — which components may write balances or ledger entries. If the answer is "many", that is finding #1.

**4. Trust boundaries** — internet↔API, service↔service, app↔provider, user↔admin, tenant↔tenant. Every crossing needs authn, authz and validation.

**5. External dependencies** — PSPs, banks, KYC, SMS, and what happens when each is down.

**6. Sensitive data** — where PII, KYC documents, card and bank data are stored, logged and transmitted.

**7. Critical tables** — wallets, ledger, transactions, payouts, settlements, users, roles, idempotency keys. Read their DDL, constraints and indexes.

**8. Critical endpoints** — anything that moves money, changes identity, or grants access.

**9. Authn/authz model** — how identity is established, how object access is decided.

**10. Financial calculations** — fee, commission, cashback, tax, interest, FX. Where they live, and whether they are duplicated.

Record what you could not determine. Gaps are findings.

## Phase 2 — Hypothesize
From the map, list where this specific system is most likely to be wrong. The base rates in fintech codebases:

1. A balance path with a read-modify-write.
2. A money endpoint with no idempotency key.
3. An endpoint that loads by id without scoping to the principal.
4. A provider timeout treated as a failure.
5. A webhook handler that trusts the payload amount, or has no dedupe.
6. A balance mutation that writes no ledger entry.
7. A job that can run twice.
8. Float money somewhere in the stack (often at the driver or the API boundary).
9. A missing unique constraint behind an "only once" business rule.
10. An admin endpoint with a role check and no scope check.

Go looking for these first. They are where the money is.

## Phase 3 — Verify with evidence
- **Read the code.** Quote it in the finding.
- **Trace the whole path**, not the function in isolation — a check may exist in middleware, a constraint may exist in the database.
- **Check the schema**, not just the ORM model.
- **Before reporting a control missing, search for it explicitly** in middleware, base classes, decorators, database constraints and gateway config. If you still cannot find it, report it as unverified and say where you looked.
- **Never exploit a live system** to prove a point.

Useful sweeps (adapt to the stack):
```bash
grep -rniE "balance\s*[-+]?=|\.balance\s*=" src/                    # read-modify-write
grep -rniE "float|double|parseFloat|Number\(" --include=*.{ts,js,java,py} src/ | grep -iE "amount|balance|price|fee"
grep -rniE "idempoten|request_id|dedup" .                            # idempotency presence
grep -rniE "findById|findOne\(\{ *id|where: *\{ *id" src/            # unscoped loads
grep -rniE "catch\s*\([^)]*\)\s*\{\s*\}" src/                        # empty catches
grep -rniE "timeout|ETIMEDOUT|ECONNRESET" src/                       # timeout handling
grep -rniE "webhook|signature|hmac" src/                             # webhook verification
grep -rniE "req\.(body|query|params)\.(user_?id|account_?id|tenant)" src/   # trusted client identity
grep -rn "UNIQUE\|CHECK\|REFERENCES" migrations/ db/                 # actual constraints
```
Grep finds candidates; only reading proves a finding.

## Phase 4–6
Classification: `../SKILL.md` section 6. Severity: `severity-model.md`. Scoring: `risk-scoring.md`. Report: `audit-report-format.md`.

## Rules
1. Map before judging.
2. Evidence or silence — but do not go silent to be safe.
3. Read the file before asserting anything about it; quote it.
4. Verify a control's absence by searching for it, not by not noticing it.
5. Never claim CONFIRMED without the code path that proves it.
6. Never invent provider behaviour, CVE numbers, regulation clauses or line numbers.
7. State what you could not access.
8. Read-only unless the user asked for fixes.
9. Rank by consequence, not by novelty.
10. Report coverage honestly — what was audited, partially audited, and skipped.

## Common mistakes
- File-by-file review with no architectural understanding.
- Reporting linter output as an audit.
- Claiming a vulnerability from a grep hit without reading the surrounding code.
- Missing a global middleware and reporting authentication as absent.
- Missing a database constraint and reporting an invariant as unenforced.
- Auditing only the code and never the schema.
- Padding a report with 60 low findings so it looks thorough.
- Starting to fix things mid-audit and losing the thread.

## Review checklist
- [ ] Scope and access stated, including what could not be examined
- [ ] Money map drawn; every arrow assessed for atomicity, idempotency and reconciliation
- [ ] Trust boundaries and financial boundaries identified
- [ ] Schema read directly (DDL, constraints, indexes)
- [ ] High-base-rate hypotheses checked first
- [ ] Every finding backed by quoted code
- [ ] Absence of a control verified by searching for it
- [ ] Findings classified and rated by consequence
- [ ] Coverage table produced
