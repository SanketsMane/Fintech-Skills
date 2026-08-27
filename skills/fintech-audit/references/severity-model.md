# Severity Model

## Purpose
Rate findings by real-world consequence, consistently, so a team can triage without re-litigating every item.

## The scale

### CRITICAL — fix before production; if already in production, treat as an incident
- A user can obtain money they are not owed (double spend, duplicate credit, unbounded refund, negative-amount exploit).
- A user can read or modify another user's or tenant's financial data.
- Authentication or authorization can be bypassed on a money or identity path.
- Balances can silently diverge from the ledger with no detection.
- Money can be lost or duplicated by a normal failure (timeout, retry, redelivery).
- Secrets are exposed (in the repo, in logs, in a client bundle).
- Remote code execution, SQL injection, or arbitrary file access.
- Financial records can be deleted or silently mutated.

### HIGH — fix before the next release
- A protection is missing on a money path but exploitation requires a precondition (specific timing, a role, an unusual state).
- Idempotency absent where duplicates are likely but not yet observed.
- A race condition on a limit, counter or promo rather than on a balance.
- PII exposure to an internal-but-over-broad audience, or to a third-party SDK.
- A financial calculation is wrong in an edge case (rounding, boundary, partial refund).
- Provider timeout handling that can strand money without alerting.
- Reconciliation absent for a money flow.
- No audit trail for financial or administrative actions.
- Rate limiting absent on authentication, OTP or payment endpoints.

### MEDIUM — schedule
- A missing control with limited blast radius or a compensating control elsewhere.
- Error handling that hides failures from operators but not from users.
- Missing tests on an important path where the code is currently correct.
- Weak observability that would slow incident response.
- API contract risks (breaking changes, inconsistent errors).
- Performance issues that will bite at a foreseeable scale.
- Dependency vulnerabilities that are not reachable from your usage.

### LOW — backlog
- Defence-in-depth improvements.
- Inconsistent patterns that do not currently cause defects.
- Minor information disclosure with no practical use.
- Documentation and naming issues on a money path (worth noting because they cause future mistakes).

### INFO — observations
- Architectural notes, context, positive findings, and things to watch.
- Explicitly record what is done *well* — it tells the team what to preserve.

## Money-specific escalation rules
Apply these on top of the base rating:

1. **Anything that creates money from nothing is CRITICAL**, however unlikely.
2. **Silent beats loud.** An undetectable wrong result outranks a crash of the same magnitude — the crash gets fixed, the drift compounds.
3. **Irreversible beats reversible.** A defect on a payout path outranks the same defect on a top-up path.
4. **Cross-tenant beats single-tenant.**
5. **No detection is an escalation.** If nothing would alert, raise it one level.
6. **Volume matters.** A per-transaction error at scale outranks a one-off larger error.
7. **A missing constraint that is currently compensated by application logic is still HIGH** — the next developer will add a path that bypasses it.

## Deciding between adjacent levels
Ask, in order:
1. Can it move money incorrectly? → at least HIGH; if unauthorized gain, CRITICAL.
2. Can it expose or alter another party's data? → at least HIGH; financial data → CRITICAL.
3. Would anyone notice within a day? → if no, escalate.
4. What does exploitation require? Nothing → escalate; privileged access plus timing → consider lowering.
5. Is there a genuine compensating control **that you have verified exists**? → may lower, and say what it is.

## Rules
- Rate by consequence, not by how clever the finding is.
- Do not inflate. A report where everything is CRITICAL is triaged as noise.
- Do not deflate to be agreeable. If money can be stolen, say CRITICAL plainly.
- State the reasoning in one line so the rating can be challenged.
- Separate severity (consequence) from confidence (evidence strength). A CRITICAL with Low confidence is still worth reporting — labelled as such.

## Common mistakes
- Rating by CVSS-for-web when the impact is financial.
- Marking a missing protection CRITICAL without an exploitation path — it is HIGH unless the gain is direct.
- Downgrading because "it's on an internal endpoint" without verifying the network boundary.
- Treating a dependency CVE as CRITICAL without checking reachability.
- Rating a race condition LOW because it is "unlikely" — concurrency is the normal condition in production.
- Not escalating for absent detection.
