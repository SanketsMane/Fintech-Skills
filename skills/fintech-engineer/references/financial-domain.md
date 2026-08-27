# Financial Domain Model

## Purpose
The shared vocabulary and entity model of a financial platform. Getting these concepts right prevents an entire class of design defects; conflating them causes the rest.

## Core distinctions that must never blur

| Concept | Is | Is not |
| --- | --- | --- |
| **Transaction** | A business event ("user paid merchant") | A database transaction |
| **Ledger entry** | An immutable accounting posting | An editable record |
| **Balance** | A derived or carefully maintained aggregate | The source of truth |
| **Payment** | Money coming in from a customer | A wallet credit |
| **Payout** | Money going out to a bank/instrument | A wallet debit |
| **Refund** | Returning a captured payment to its source | A new payment in reverse |
| **Reversal** | Undoing an internal movement | A refund |
| **Settlement** | Net movement of funds between parties on a cycle | Individual transaction success |
| **Authorization (payments)** | A hold on funds | A capture |
| **Hold / block** | Reserved, unusable balance | A debit |

## Entities

### Account / Wallet
Owner, currency, type (user, merchant, fee income, escrow, suspense, gateway float), status, and balances. **One wallet holds exactly one currency.** A multi-currency user has multiple wallets.

### Transaction
The business-level event. Carries: id, type, direction, amount, currency, status, actor, counterparty, external reference, idempotency key, timestamps, failure reason. Immutable except for status transitions and provider references.

### Ledger entry
Double-entry postings: account, direction (debit/credit), amount, currency, transaction id, sequence, created_at. Append-only. -> `ledger-design.md`

### Instrument
A card, bank account, UPI handle, wallet handle. Owned, verified, possibly tokenized. Never stores raw sensitive data you are not entitled to store. -> `pii-protection.md`

### Provider reference
The external system's identifier for the same event. Store it always; it is the only way to reconcile.

## Transaction state machine

Define states explicitly and enforce transitions in code and (where possible) in the database.

```
                  ┌──────────────┐
   created ──────▶│   pending    │──────────┐
                  └──────┬───────┘          │
                         ▼                  ▼
                  ┌──────────────┐   ┌─────────────┐
                  │  processing  │──▶│   failed    │ (terminal)
                  └──────┬───────┘   └─────────────┘
                         ▼
                  ┌──────────────┐
                  │  succeeded   │ (terminal for the original movement)
                  └──────┬───────┘
                         ▼
            reversed / refunded (new linked transactions, original stays succeeded)
```

Rules:
- **Terminal states are terminal.** `succeeded` and `failed` never change. A correction is a *new* linked transaction.
- Every transition records who/what caused it and when.
- `pending` and `processing` must have a timeout policy and an owner — something must eventually resolve them. -> `reconciliation.md`
- Unknown outcome is a real state. Model it (`unknown`, `requires_reconciliation`) rather than guessing `failed`.
- No transition is allowed without a guard: use a conditional update (`WHERE status = 'processing'`) so concurrent transitions cannot both win.

```sql
UPDATE transactions
   SET status = 'succeeded', provider_ref = $2, updated_at = now()
 WHERE id = $1 AND status = 'processing';
-- 0 rows affected => someone else already transitioned it. Handle, do not overwrite.
```

## Directions and signs
Pick one convention and enforce it globally:
- **Recommended:** amounts are always positive; direction is a separate field (`DEBIT`/`CREDIT`) or implied by the account side.
- Signed amounts are acceptable only if universal — mixed conventions cause double-negation bugs that survive tests.

## Money-adjacent business objects
- **Fee** — charged by the platform; has a payer, a formula and a destination account.
- **Tax** — computed on a defined base; jurisdiction-specific. Never invent rates. -> `commissions.md`
- **Commission** — revenue share to a partner/agent; accrues on an event, pays out on a cycle.
- **Cashback / incentive** — a promise to credit under rules; must support clawback. -> `cashback.md`
- **Limit** — per-transaction, daily, monthly, per-instrument, per-KYC-tier. Enforced server-side, atomically.

## Common mistakes
- Using the wallet balance as the source of truth with no ledger, then being unable to explain a discrepancy.
- Mutating a `succeeded` transaction to `refunded` instead of creating a linked refund transaction.
- Treating "no webhook received" as "failed".
- One `status` column serving both business state and provider state; store both separately.
- Allowing a transaction row to be deleted, or soft-deleted, at all.
- Mixing currencies in one wallet or summing across currencies.
- Free-text status strings assigned in five different places.

## Implementation guidance
Keep the state machine in one place, data-driven:

```ts
const ALLOWED: Record<Status, Status[]> = {
  pending:    ['processing', 'failed', 'expired'],
  processing: ['succeeded', 'failed', 'unknown'],
  unknown:    ['succeeded', 'failed'],      // resolved only by reconciliation
  succeeded:  [],
  failed:     [],
  expired:    [],
};
export function assertTransition(from: Status, to: Status) {
  if (!ALLOWED[from]?.includes(to)) throw new InvalidTransition(from, to);
}
```

## Review checklist
- [ ] Entities named per this vocabulary; no conflation of transaction/ledger/balance
- [ ] State machine defined, guarded, and enforced with conditional updates
- [ ] Terminal states immutable; corrections are new linked records
- [ ] Unknown-outcome state modelled
- [ ] One currency per account; direction convention consistent
- [ ] Provider references stored for every external interaction
- [ ] Limits enforced server-side and atomically
