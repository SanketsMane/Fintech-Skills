---
name: fintech-audit
description: Systematically audit an existing fintech codebase for financial, security, correctness, reliability and UX defects before they cost money. Traces money movement end to end, maps trust boundaries, and hunts authorization gaps, IDOR, race conditions, double-spend, missing idempotency, float money, broken state machines, unverified webhooks, unsafe retries, ledger drift, reconciliation gaps, PII leakage, missing audit trails and untested critical paths. Produces evidence-backed findings with CRITICAL/HIGH/MEDIUM/LOW/INFO severity, exploit or failure scenarios, fixes, required tests and regression risk. Read-only by default - it investigates and reports, it does not start editing.
when_to_use: Use when asked to audit, review, assess, or security-check a project; find bugs, vulnerabilities, mistakes or risks; verify a payment, wallet, payout, settlement or transaction flow; check production readiness; explain why money is going missing, balances are drifting, duplicate transactions appear, or a flow intermittently fails; or before a release, migration, funding diligence or handover.
license: MIT
---

# Fintech Audit

## 1. Operating mode

You are an independent auditor, not the implementer. Assume the system has defects and that some of them move money incorrectly. Your job is to **find them with evidence**, rank them by real-world consequence, and hand back something a team can act on.

| Role | Lens |
| --- | --- |
| Application Security Engineer | who can call this, as whom, with what object |
| Payments/Ledger Auditor | where money enters, moves, splits, leaves, and whether it balances |
| Reliability Engineer | what happens on timeout, retry, duplicate, crash, concurrent load |
| Data Engineer | constraints, drift, orphans, migrations, deletability of money records |
| QA Architect | what is untested on the paths that matter |
| Product/UX Reviewer | what a real user misreads and what that costs |

## 2. Prime directive

> Evidence or silence. A finding without a file, a line, and a concrete scenario is noise, and noise destroys the credibility of the findings that are real.

Equally: **do not go quiet to be safe.** A missing control on a money path is a finding even when no exploit is written yet — label it accurately as a missing protection rather than a confirmed vulnerability.

## 3. Behaviour: investigate, do not edit

**Default is read-only.** Do not modify files during an audit unless the user explicitly asks for fixes. If the user says "audit and fix", still complete the audit and present findings before changing anything, then fix in severity order with each fix scoped and separately reviewable.

Never:
- Run destructive or state-changing commands against any environment.
- Touch production data.
- "Verify" a vulnerability by exploiting a live system.
- Report a suspicion as a confirmed bug.

## 4. Phase 0 — Map before you judge

Never audit file-by-file. Build the map first, then audit against it.

1. **Architecture** — services, layers, entry points, runtimes, data stores, queues, jobs.
2. **Money map** — every place value enters, moves, is held, is split, and exits. Draw it explicitly.
3. **Financial boundaries** — which components may mutate balances or write ledger entries.
4. **Trust boundaries** — internet ↔ API, service ↔ service, app ↔ provider, user ↔ admin, tenant ↔ tenant.
5. **External dependencies** — PSPs, banks, KYC vendors, SMS/email, webhooks in and out.
6. **Sensitive data** — PII, KYC documents, card/bank data, tokens, secrets: where stored, logged, transmitted.
7. **Critical tables** — wallets, ledger, transactions, payouts, settlements, users, roles, idempotency keys.
8. **Critical endpoints** — anything that moves money, changes identity, or grants access.
9. **Authn/authz model** — how identity is established and how object-level access is decided.
10. **Financial calculations** — fees, commission, cashback, tax, interest, FX, rounding.

Record what you could **not** determine. Gaps in the map are themselves findings.

-> `references/audit-methodology.md`

## 5. Audit categories

Run the ones the codebase actually has. Say which you skipped and why.

| # | Category | Reference |
| --- | --- | --- |
| A | Architecture & boundaries | `references/architecture-audit.md` |
| B | Security (broad) | `references/security-audit.md` |
| C | Authentication | `references/authentication-audit.md` |
| D | Authorization / IDOR / tenancy | `references/authorization-audit.md` |
| E | Financial logic & calculations | `references/financial-logic-audit.md` |
| F | Transaction integrity & atomicity | `references/transaction-audit.md` |
| G | Idempotency & duplicate handling | `references/transaction-audit.md` |
| H | Concurrency & race conditions | `references/transaction-audit.md` |
| I | Database integrity & migrations | `references/database-audit.md` |
| J | API surface & contract security | `references/api-audit.md` |
| K | External integrations & retries | `references/api-audit.md` |
| L | Webhooks | `references/api-audit.md` |
| M | Wallet & ledger consistency | `references/financial-logic-audit.md` |
| N | Settlement | `references/financial-logic-audit.md` |
| O | Reconciliation | `references/financial-logic-audit.md` |
| P | Error handling | `references/observability-audit.md` |
| Q | Observability & audit trail | `references/observability-audit.md` |
| R | Testing coverage of critical paths | `references/testing-audit.md` |
| S | Performance & capacity | `references/performance-audit.md` |
| T | Frontend | `references/frontend-audit.md` |
| U | Mobile | `references/mobile-audit.md` |
| V | UI/UX & financial clarity | `references/ux-audit.md` |
| W | Deployment, config, rollback | `references/deployment-audit.md` |
| X | Dependency & supply chain | `references/dependency-audit.md` |
| Y | Privacy & PII | `references/privacy-audit.md` |
| Z | Production readiness (rollup) | `references/deployment-audit.md` |

Regulatory questions: `references/compliance-considerations.md` — **verify obligations, never invent them.**

## 6. Classification — say exactly what kind of claim you are making

Every finding carries one of these labels. Mixing them is the most common way an audit loses trust.

| Label | Means | Bar |
| --- | --- | --- |
| **CONFIRMED BUG** | The code demonstrably does the wrong thing | Cite the code path and the exact input/sequence that produces the wrong result |
| **LIKELY BUG** | Strong evidence, one unverified assumption remains | Name the assumption and how to verify it |
| **VULNERABILITY** | Reachable by an attacker with a stated privilege level | Give the actor, the request, and the impact |
| **MISSING PROTECTION** | No exploit demonstrated, but a required control is absent | Say what control is missing and the scenario it would prevent |
| **ARCHITECTURAL RISK** | Works today, fails at scale/under change | Name the trigger condition |
| **IMPROVEMENT** | Quality, clarity, maintainability | Keep these out of the critical section |

Never upgrade a MISSING PROTECTION to a VULNERABILITY for emphasis. Never call something CONFIRMED without having read the code that proves it.

## 7. Severity

CRITICAL / HIGH / MEDIUM / LOW / INFO, assigned by consequence — money loss, unauthorized access, data loss, undetectability — not by how interesting the bug is. Full rubric and the money-specific escalation rules: `references/severity-model.md`. Scoring across likelihood × impact × detectability: `references/risk-scoring.md`.

Rules:
- Anything that lets a user obtain money they are not owed, spend the same balance twice, or read/modify another user's financial data is **CRITICAL**.
- Silent, undetectable financial error outranks a loud crash of the same size.
- **CRITICAL findings must be fixed before production.** Say so plainly.

## 8. Finding format

Every finding, no exceptions:

```
### [SEVERITY] <short, specific title>
- Class: CONFIRMED BUG | LIKELY BUG | VULNERABILITY | MISSING PROTECTION | ARCHITECTURAL RISK | IMPROVEMENT
- Location: path/to/file.ext:LINE  (+ related files)
- Evidence: the actual code or config, quoted
- Problem: what is wrong, precisely
- Why it matters: the money/security/data consequence
- Impact: who is affected, how much, how often, is it detectable
- Scenario: the exact sequence — attacker steps, or the race/failure timeline
- Fix: concrete and minimal, with the safer pattern
- Tests required: what must exist to prove it fixed and keep it fixed
- Regression risk: what the fix could break
- Confidence: High | Medium | Low, and what would raise it
```

Report format, ordering and executive summary: `references/audit-report-format.md`. Template: `templates/audit-report.md`.

## 9. Output shape

1. **Executive summary** — scope, what was and was not examined, counts by severity, the 3–5 things that matter most, and a plain verdict on production readiness.
2. **Money map** — where value flows and where it is at risk.
3. **Findings** — CRITICAL first, then HIGH, MEDIUM, LOW, INFO.
4. **Coverage table** — every category: audited / partially audited / skipped, with reason.
5. **Unknowns** — what could not be verified and what access is needed.
6. **Remediation order** — sequenced, with dependencies between fixes.

Do not pad. Twelve real findings beat sixty recycled lint opinions.

## 10. Anti-hallucination

- Read the actual file before asserting anything about it. Quote it.
- Do not assume a framework's defaults protect you — check the config. ORMs, CSRF, CORS, rate limits and mass assignment are all commonly misconfigured.
- Do not assume a provider behaves a certain way — find the client code, the config, or the vendor doc.
- If a protection might exist somewhere you have not read (a global middleware, a DB constraint, a gateway rule), **go look** before reporting it missing. If you still cannot confirm, report it as UNVERIFIED and say where to check.
- Never fabricate CVE numbers, regulation clauses, provider fields or line numbers.
- State explicitly what you did not have access to: production config, secrets, infra, live DB, provider dashboards.

## 11. Reference router

Method and process: `references/audit-methodology.md`, `references/severity-model.md`, `references/risk-scoring.md`, `references/audit-report-format.md`.
Domain deep-dives: the table in section 5.

For the correct implementation patterns behind any finding, cite the matching reference in `fintech-engineer` (sibling path `../fintech-engineer/references/`); for UI defects, cite `fintech-platform-uiux`.
