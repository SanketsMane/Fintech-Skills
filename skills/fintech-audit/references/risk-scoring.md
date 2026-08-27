# Risk Scoring

## Purpose
Rank findings within a severity band so the team knows what to fix first, using dimensions that matter for financial systems.

## The dimensions

**Likelihood** — how probable is this in normal operation?
| Score | Meaning |
| --- | --- |
| 5 | Happens routinely (retries, concurrency, duplicate webhooks — these are certain) |
| 4 | Happens regularly under load or in edge cases |
| 3 | Requires an unusual but plausible sequence |
| 2 | Requires a deliberate attempt with normal access |
| 1 | Requires privileged access plus precise timing |

**Impact** — what does it cost when it happens?
| Score | Meaning |
| --- | --- |
| 5 | Direct unauthorized money movement, or cross-tenant financial data exposure |
| 4 | Money stranded, drift, or PII exposure |
| 3 | Incorrect data, degraded service, wrong reports |
| 2 | Operational friction, poor diagnosis |
| 1 | Cosmetic or theoretical |

**Detectability (inverted)** — would anyone notice?
| Score | Meaning |
| --- | --- |
| 5 | Nothing would detect it; found months later during an audit |
| 4 | Detected only by a manual review or a customer complaint |
| 3 | Detected by reconciliation within a day |
| 2 | Alerts fire within an hour |
| 1 | Fails loudly and immediately |

**Blast radius**
| Score | Meaning |
| --- | --- |
| 5 | All users / all tenants / the whole ledger |
| 4 | A class of users or a whole flow |
| 3 | Many individual records |
| 2 | A single user or transaction at a time |
| 1 | Isolated |

**Remediation cost** (used for sequencing, not for severity)
| Score | Meaning |
| --- | --- |
| 1 | Config or a one-line fix |
| 2 | Contained code change |
| 3 | Code + migration |
| 4 | Architectural change |
| 5 | Architectural change plus data remediation |

## Score
```
Risk = Likelihood × Impact × Detectability × (BlastRadius / 5)
```
Use it to **order** findings within a severity band. It never overrides the severity rules in `severity-model.md` — a money-creation defect is CRITICAL even if its computed score is modest.

Priority for sequencing: highest risk first; among similar risks, lowest remediation cost first (quick high-value wins), except that CRITICAL items are always sequenced first regardless of cost.

## Worked examples

**Balance read-modify-write on withdrawal**
- Likelihood 5 (concurrency is normal), Impact 5 (unauthorized money out), Detectability 4 (found by reconciliation, possibly a day later), Blast 4
- Risk = 5×5×4×0.8 = **80** → CRITICAL, fix first.

**Missing rate limit on OTP resend**
- Likelihood 4, Impact 3 (SMS cost, brute-force enabler), Detectability 2 (bill and logs show it), Blast 3
- Risk = 4×3×2×0.6 = **14.4** → HIGH.

**No audit log on admin balance adjustments**
- Likelihood 2 (needs an admin), Impact 4, Detectability 5 (nothing records it — that is the finding), Blast 4
- Risk = 2×4×5×0.8 = **32** → HIGH, and the detectability score is why.

**Dependency CVE in an unused code path**
- Likelihood 1, Impact 3, Detectability 2, Blast 2
- Risk = 1×3×2×0.4 = **2.4** → LOW/MEDIUM depending on patch availability.

## Rules
1. Score with the code in front of you, not from the finding title.
2. Concurrency, retries and duplicate deliveries are **Likelihood 5** — they are guaranteed, not hypothetical.
3. Detectability is where financial systems differ from ordinary web apps; weight it seriously.
4. Never use the score to argue a money-creation defect down.
5. Show the dimension scores in the report so the rating can be challenged.
6. Remediation cost informs sequencing, never severity.

## Common mistakes
- Treating a race condition as low likelihood.
- Ignoring detectability, so silent drift ranks below a loud crash.
- Scoring theoretical maximum impact rather than realistic impact.
- Using the number to override judgment.
- Not showing the inputs, making the score unarguable and therefore untrusted.
