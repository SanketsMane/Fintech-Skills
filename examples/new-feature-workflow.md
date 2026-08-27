# Example — New Feature Workflow

The full path for a HIGH/CRITICAL feature, with the prompts that trigger the right behaviour and what Claude should do at each step.

**Feature:** merchants can withdraw their available balance to a verified bank account.

---

## The prompt

```
Add a withdrawal feature so merchants can move their available balance to a
verified bank account. We use Razorpay Payouts. Follow the fintech-engineer skill.
```

The description of `fintech-engineer` matches on "withdrawal", "balance", "payout" — Claude loads it automatically. You can also invoke it explicitly with `/fintech-engineer`.

---

## Phase 1 — Frame (Claude states this back)

```
Requirement:  Merchant withdraws available balance to a verified bank account.
Money moves:  merchant_wallet.available -> payout_clearing -> merchant's bank.
              Irreversible once the provider accepts it.
Risk class:   CRITICAL
Actors:       merchant (own wallet only), admin (approve above threshold), system (webhook)
Unknowns:     Razorpay payout idempotency semantics (UNKNOWN — verify in the client + vendor docs)
              Fee policy for withdrawals (UNKNOWN — business decision, asking)
```

**Claude should ask now**, before building: withdrawal fee, minimum/maximum, settlement timing expectation, whether admin approval is needed above a threshold. These change the money path; guessing them wastes the whole implementation.

---

## Phase 2 — Discover

Claude inspects, and reports what it found:
- `migrations/` — is money `NUMERIC` or minor units? Does `wallets` have a `held` column? Is there a `CHECK (available >= 0)`?
- The existing payment flow — the established pattern for provider calls, idempotency and webhooks.
- `payment.service.ts` — does a provider adapter already exist?
- The auth middleware and the authorization pattern for merchant-owned resources.
- Existing webhook handler — signature verification, dedupe.
- The ledger — does one exist, and what are the account codes?
- Tests — what patterns exist for integration tests with a real DB?

> If there is no `held` column and no ledger, those are findings to raise **before** implementing, not after.

---

## Phase 3 — Impact analysis

Claude fills `../skills/fintech-engineer/templates/impact-analysis.md`. Key rows:

| Question | Answer |
| --- | --- |
| What reads the balance afterwards? | wallet API, merchant dashboard, settlement job, statements |
| Which screens change? | wallet home (held balance now non-zero), transaction list (new type), new withdrawal flow |
| What if it runs twice? | Two payouts. Prevented by `UNIQUE (actor_id, idempotency_key)` |
| Concurrent withdrawals? | Both could pass a naive balance check → atomic conditional update required |
| Provider timeout? | Outcome unknown → status `UNKNOWN`, **funds stay held**, reconciler resolves |
| Provider succeeds, our write fails? | Row stays `PROCESSING`; reconciliation applies the terminal state |

---

## Phase 4 — Design (written down)

```
Money:        existing convention — BIGINT minor units, currency on the wallet
States:       PENDING -> PROCESSING -> SUCCEEDED | FAILED | UNKNOWN
Atomicity:    TX1 = validate + authorize + hold funds + insert payout + ledger + outbox
              provider call OUTSIDE any transaction
              TX2 = guarded transition + settle hold + ledger
Concurrency:  UPDATE wallets SET available = available - $1, held = held + $1
               WHERE id = $2 AND status='ACTIVE' AND available >= $1   (check rowCount)
Idempotency:  client Idempotency-Key, UNIQUE (actor_id, key); same key sent to Razorpay
Authorization: merchant may withdraw only from their own wallet; step-up auth required;
              admin approval above ₹1,00,000 (maker != checker)
Ledger:       initiate  DR merchant_wallet / CR payout_clearing
              success   DR payout_clearing / CR bank_settlement
              failure   DR payout_clearing / CR merchant_wallet
Unknown:      status UNKNOWN, resolver polls Razorpay with backoff; never auto-retry
Observability: audit record per transition; metrics by count and value; alert on
              UNKNOWN > 15 min and on payout success rate drop
```
Recorded in `../skills/fintech-engineer/templates/decision-note.md` because this is CRITICAL.

---

## Phase 5 — UX (load `fintech-platform-uiux`)

```
Also build the withdrawal UI. Use the fintech-platform-uiux skill.
```

Three steps — destination → amount → review — per `../skills/fintech-platform-uiux/references/payout-ui.md`:
- Beneficiary list shows the **bank-verified name** and masked account.
- Amount screen shows available balance, min/max, remaining daily limit, fee-aware "use max".
- Review shows amount, fee, **what the merchant receives**, expected arrival, and "cannot be cancelled".
- Button: "Withdraw ₹1,250.00".
- Submitted → processing state with reference and "do not submit again".
- Wallet home now shows "On hold" as a separate labelled line.

---

## Phase 6 — Implement

Smallest correct change, matching existing patterns. No new HTTP client, no second money type.

---

## Phase 7 — Verify (and actually run it)

From `../skills/fintech-engineer/templates/test-plan.md`, the ones that matter most here:
- 20 parallel withdrawals of the full balance → exactly one succeeds, balance 0, ledger balanced.
- Same idempotency key twice, sequentially and concurrently → one payout row.
- Provider timeout → status `UNKNOWN`, `held` unchanged, **hold not released**.
- Provider 4xx → `FAILED`, hold released, ledger balanced.
- Ledger write forced to fail → nothing persisted.
- Another merchant's wallet id → 404, nothing written.
- Duplicate and out-of-order webhooks → one effect, terminal state not regressed.

Claude reports: `npm run test:integration` → 34 passed. Not verified: live Razorpay sandbox (no credentials).

---

## Phase 8 — Readiness

`../skills/fintech-engineer/templates/readiness-checklist.md` completed, with an honest **Not verified** section and a plain verdict.

---

## What "done" looks like in the response

- Risk class stated up front
- Business questions asked before implementation, not assumed
- Impact analysis and decision note written
- Failure modes enumerated with the unknown-outcome path designed
- Tests written **and executed**, with the command and result
- Unverified items listed explicitly
- Regression surface named (wallet API, dashboard, settlement job, statements)
