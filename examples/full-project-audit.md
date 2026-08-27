# Example — Full Project Audit

What a complete `fintech-audit` run looks like end to end.

---

## The prompt

```
Audit this project before we go live. It's a wallet + payments platform,
Node/TypeScript, Postgres, Razorpay. Find everything that could cost us money.
```

"audit", "before we go live" → `fintech-audit` loads and Claude switches to investigate-first mode: **read-only, evidence-driven, no edits.**

---

## Phase 0 — Scope

```
In scope:      api-service (main@a1b2c3d), worker-service, migrations, web-dashboard
Out of scope:  infrastructure, mobile app, Razorpay account configuration
Access:        source code and migrations only — no database, no logs, no environments
Not verifiable: deployed schema vs migrations, live provider behaviour, alert routing,
                actual production configuration
```

Stated upfront so the report's confidence levels are meaningful.

---

## Phase 1 — Map (before any judgement)

**Money map**
```
customer card ─> Razorpay ─> gateway_clearing ─> user_wallet ─┬─> merchant_wallet ─> settlement ─> bank
                                                              ├─> fee_income
                                                              └─> payout_clearing ─> bank (payout)
```

| Flow | Entry | Atomic? | Idempotent? | Reconciled? |
| --- | --- | --- | --- | --- |
| Top-up | POST /payments | Yes | Yes (unique key) | Daily vs Razorpay |
| Wallet transfer | POST /transfers | **No** | **No** | **No** |
| Payout | POST /payouts | Partial | Yes | **No** |
| Cashback | job + webhook | Yes | **No** | – |

The three "No"s are where the findings will be.

**Critical tables** read from migrations: `wallets`, `transactions`, `payouts`, `payments`, `cashback_grants`, `idempotency_keys`. **No `ledger_entries` table exists** — that is finding #1 territory.

**Trust boundaries**: internet→API (JWT), API→worker (shared DB), API→Razorpay, user→admin (role only), no multi-tenancy.

---

## Phase 2 — Hypothesize, then verify

Working from the base rates in `../skills/fintech-audit/references/audit-methodology.md`, and confirming each in code.

---

## Phase 3 — The report (abbreviated)

### Executive summary
```
Audited api-service, worker-service and migrations at a1b2c3d on 2026-08-27.
Findings: 4 CRITICAL · 9 HIGH · 12 MEDIUM · 7 LOW · 5 INFO

The four that matter most:
 1. No double-entry ledger. Balances are the only record of money, and nothing
    reconciles them. A wrong balance is undetectable and unexplainable. (F-001)
 2. Wallet transfer uses read-modify-write with no lock or constraint
    (transfer.service.ts:74) — concurrent transfers overdraw. (F-002)
 3. Razorpay webhook credits the payload amount without matching the local
    payment record (webhook.controller.ts:91) — a replayed or forged webhook
    credits arbitrary amounts. (F-003)
 4. Payout timeouts are recorded as FAILED and the hold is released
    (payout.service.ts:188) — money leaves while our records say it did not. (F-004)

Production readiness: NOT READY. Findings 1–4 permit unauthorized money movement
or undetectable loss and must be fixed and tested before real funds flow.
```

### Selected findings

```markdown
### [CRITICAL] F-001 — No ledger; balances are the sole record of money

- Class: ARCHITECTURAL RISK (with CONFIRMED consequences)
- Confidence: High
- Location: migrations/ (no ledger table), wallet.service.ts:40-160
- Risk: L5 × I5 × D5 × B5/5 = 125

Evidence: the migrations directory contains wallets, transactions, payments,
payouts and cashback_grants. There is no ledger_entries table. wallet.service.ts
mutates `balance` directly in six places (lines 44, 71, 98, 120, 141, 158),
three of which write no transaction row at all (admin adjustment, cashback,
promotional credit).

Problem: there is no double-entry record, so no way to prove the books balance,
no counter-account for credits, and no basis for reconciliation.

Why it matters: when a balance is wrong — and with F-002 present it will be —
there is no way to determine by how much, since when, or why. Money created by a
bug is indistinguishable from money that was legitimately credited.

Fix: introduce ledger_accounts + ledger_entries (append-only, entries written in
the same transaction as every balance change), define system accounts
(gateway_clearing, fee_income, cashback_expense, payout_clearing, suspense),
route all six mutation sites through one service method, and add a continuous
balance-vs-ledger reconciliation job with zero-tolerance alerting.
This is a phased change — see the remediation sequence.

Tests: every balance-changing operation asserts balanced ledger entries;
a reconciliation test that detects an injected discrepancy.

Regression risk: high — all six mutation sites change. Sequence after F-002 so
the concurrency fix and the ledger introduction land together on the same paths.
```

```markdown
### [CRITICAL] F-003 — Webhook credits the payload amount without verification

- Class: VULNERABILITY
- Confidence: High
- Location: webhook.controller.ts:78-101

Evidence:
    const event = JSON.parse(req.body.toString());
    if (!verifySignature(req.body, req.header('X-Razorpay-Signature'))) return res.status(401).end();
    if (event.event === 'payment.captured') {
      await walletService.credit(event.payload.payment.entity.notes.user_id,
                                 BigInt(event.payload.payment.entity.amount));   // <-- payload amount
    }
    res.status(200).end();

Problem: three defects in one handler.
  (a) The credit amount and the target user come from the payload, not from our
      own payment record.
  (b) There is no event-id dedupe — Razorpay retries deliver the same event
      repeatedly, and each one credits again.
  (c) There is no timestamp check, so a captured request can be replayed.

Why it matters: (b) alone causes duplicate credits under normal provider retries.
Combined with (a), any weakness in signature handling — including a rotated or
leaked secret — becomes direct money creation.

Scenario: Razorpay retries a payment.captured event after a 200 is delayed.
The handler credits the wallet a second time. The user's balance increases by the
payment amount again. Nothing detects it (see F-001).

Fix: persist every event with UNIQUE (provider, event_id) before processing;
look up the local payment by provider reference; compare amount and currency and
refuse to process on mismatch; apply a guarded transition and credit only when
rowCount === 1; enforce timestamp tolerance; process asynchronously after a fast ack.

Tests: duplicate delivery → one credit; amount mismatch → not processed, flagged;
out-of-order delivery → terminal state not regressed; invalid signature → 401.

Regression risk: low; the handler is self-contained. Verify the raw body is still
used for signature verification after any body-parser change.
```

### Coverage
| Category | Status | Notes |
| --- | --- | --- |
| Architecture, Security, Authn, Authz, Financial logic, Transactions, Idempotency, Concurrency, API, Webhooks, Error handling, Observability, Testing | Audited | |
| Database integrity | Partial | Deployed schema not verifiable — migrations only |
| Performance | Partial | Reasoned from code; no profiling data |
| Frontend | Audited | web-dashboard only |
| Mobile | Skipped | Out of scope |
| Deployment | Skipped | No infrastructure access |
| Privacy | Audited | Third-party SDK behaviour unverified |

### Unknowns
```
- Whether the deployed database matches the migrations               (needs DB access)
- Whether a gateway enforces rate limiting                           (needs infra access)
- Razorpay's idempotency retention window                            (needs vendor confirmation)
- Whether any alerting exists at all                                 (needs monitoring access)
```

### Remediation sequence
| Order | Finding | Why now | Depends on |
| --- | --- | --- | --- |
| 1 | F-003 webhook verification | Active duplicate-credit path under normal retries | — |
| 2 | F-002 transfer concurrency | Overdraft on a live path | — |
| 3 | F-004 payout timeout handling | Money leaves undetected | — |
| 4 | F-001 ledger + reconciliation | Makes 1–3 detectable; large change | 2 |
| 5 | F-006 authorization gaps (4 endpoints) | Cross-user data access | — |

### What is done well
```
- Payments use an idempotency key enforced by a unique constraint (migrations/011).
- Money is stored as BIGINT minor units consistently, with no float on the API boundary.
- The Razorpay client is wrapped behind an interface with explicit timeouts.
- Migrations follow expand/contract with reversible down steps.
```

### Compliance note
```
This report assesses engineering practice and does not certify compliance with
any regime. Flagged for compliance review: retention policy for KYC documents
(none implemented), and whether card data handling stays within the provider's
scope (appears to, but Razorpay Checkout configuration was not verifiable).
```

---

## After the audit

The user decides what to fix. If they say "fix the criticals", Claude switches to `fintech-engineer` and works through the remediation sequence — each fix scoped, tested and separately reviewable, not one enormous commit.
