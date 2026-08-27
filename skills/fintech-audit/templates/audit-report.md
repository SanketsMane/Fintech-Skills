# Fintech Audit Report — <system name>

**Date:** **Auditor:** **Commit / version:**

> Reference: `../references/audit-report-format.md`

---

## 1. Executive summary

**Scope:** <repos, services, commit>
**Findings:** _ CRITICAL · _ HIGH · _ MEDIUM · _ LOW · _ INFO

**The issues that matter most**
1. <finding — one line, with file:line and the money consequence>
2.
3.

**Production readiness:** READY / NOT READY / READY WITH CONDITIONS
<One paragraph stating plainly what must be fixed before real money flows.>

---

## 2. Scope and access

| | |
| --- | --- |
| In scope | |
| Out of scope | |
| Access available | <source / schema / test env / logs / provider dashboards> |
| Not verifiable | <state explicitly> |

---

## 3. Money map

```
<draw the flow: where value enters, moves, is held, splits, exits>
```

| Flow | Entry point | Atomic? | Idempotent? | Reconciled? | Findings |
| --- | --- | --- | --- | --- | --- |

---

## 4. Findings

### [SEVERITY] F-001 — <short specific title>

- **Class:** CONFIRMED BUG / LIKELY BUG / VULNERABILITY / MISSING PROTECTION / ARCHITECTURAL RISK / IMPROVEMENT
- **Confidence:** High / Medium / Low — <what would raise it>
- **Location:** `path/file.ext:LINE` (+ related)
- **Risk score:** L_ × I_ × D_ × B_/5 = _

**Evidence**
```
<quoted code or config>
```

**Problem**
<precisely what is wrong>

**Why it matters**
<the money / security / data consequence>

**Impact**
<who, how much, how often, is it detectable>

**Scenario**
<exact sequence: attacker steps, or race/failure timeline>

**Fix**
```
<concrete, minimal, with the safer pattern>
```

**Tests required**
- <test that fails before and passes after>

**Regression risk**
<what the fix could break; other call sites>

---

<repeat per finding, CRITICAL first>

---

## 5. Coverage

| Category | Status | Notes |
| --- | --- | --- |
| A Architecture | Audited / Partial / Skipped | |
| B Security | | |
| C Authentication | | |
| D Authorization | | |
| E Financial logic | | |
| F Transaction integrity | | |
| G Idempotency | | |
| H Concurrency | | |
| I Database integrity | | |
| J API security | | |
| K External integrations | | |
| L Webhooks | | |
| M Wallet / ledger | | |
| N Settlement | | |
| O Reconciliation | | |
| P Error handling | | |
| Q Observability | | |
| R Testing | | |
| S Performance | | |
| T Frontend | | |
| U Mobile | | |
| V UI/UX | | |
| W Deployment | | |
| X Dependency security | | |
| Y Privacy | | |
| Z Production readiness | | |

---

## 6. Unknowns

| Unknown | Why it could not be verified | Access needed |
| --- | --- | --- |

---

## 7. Remediation sequence

| Order | Finding | Why now | Depends on | Est. effort |
| --- | --- | --- | --- | --- |

---

## 8. What is done well

- <specific, so the team knows what to preserve>

---

## 9. Compliance note

> This report assesses engineering practice. It does not determine regulatory obligations
> and does not certify compliance with any regime. Items flagged for compliance review:
> <list, with the question each raises>
