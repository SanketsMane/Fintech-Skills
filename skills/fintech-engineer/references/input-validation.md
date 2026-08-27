# Input Validation

## Purpose
Reject malformed, hostile or business-invalid input at the boundary, before it reaches money logic — and normalize what is accepted so downstream code can rely on it.

## Principles
- Validate at the trust boundary, once, thoroughly; then trust the typed object inside.
- Allowlist what is permitted rather than blocklisting what is known bad.
- **Validation is not authorization and not business-rule enforcement.** All three are required.
- Client-side validation is UX. Server-side validation is security.

## Rules

1. **Schema-validate every request** (zod/Joi/class-validator, Bean Validation, pydantic, struct tags). Reject unknown fields on money endpoints.
2. **Type, format, range and business validity** — all four:
   - type: is it a string/integer?
   - format: ISO 4217, UUID, E.164, IFSC/IBAN pattern, ISO 8601
   - range: > 0, ≤ per-transaction limit, ≤ available balance
   - business: is this beneficiary active, is this account allowed to transact, is KYC sufficient
3. **Amounts**: positive, non-zero, within min/max, correct precision for the currency, and parsed as an exact type. Reject `"1e5"`, `"0.001"` for a 2-decimal currency, `-0`, `NaN`, `Infinity`, and numeric strings with spaces or separators.
4. **Currency**: an allowlisted ISO 4217 code, and one the account actually supports.
5. **Identifiers**: validated format and existence, then authorization — never one without the other.
6. **Normalize before validating and before storing**: trim, Unicode NFC, case-fold emails, strip formatting from phone/account numbers. Compare normalized values.
7. **Bound everything**: string lengths, array sizes, page sizes, upload sizes, date ranges, nesting depth.
8. **Reject at the edge with a clear, non-leaking error**; return all field errors at once for forms, not one at a time.
9. **Validate on every path**: HTTP, GraphQL, queue consumers, webhooks, CSV/bulk imports, admin tools and internal scripts.
10. **Never build queries or commands from raw input.** -> `injection-prevention.md`

## Implementation guidance

```ts
import { z } from 'zod';

const AmountMinor = z.union([z.number().int(), z.string().regex(/^\d{1,15}$/)])
  .transform(v => BigInt(v))
  .refine(v => v > 0n, 'amount must be positive')
  .refine(v => v <= 10_000_000_00n, 'amount exceeds maximum');

export const CreatePayout = z.object({
  amount_minor:   AmountMinor,
  currency:       z.enum(['INR', 'USD']),
  beneficiary_id: z.string().uuid(),
  purpose:        z.enum(['SETTLEMENT', 'REFUND', 'PAYOUT']),
  metadata:       z.record(z.string().max(200)).optional(),
}).strict();      // <- unknown keys rejected
```

Then, separately, business validation inside the transaction:
```ts
// format ok != allowed. These must run server-side, atomically, on live data.
assertBeneficiaryBelongsTo(actor, dto.beneficiary_id);
assertBeneficiaryActiveAndVerified(dto.beneficiary_id);
assertWithinKycLimits(actor, dto.amount_minor);
assertSufficientBalance(actor.walletId, dto.amount_minor);   // inside the same TX as the debit
```

### Fintech-specific formats
Validate structurally, then verify with an authoritative source where one exists — never assume a regex proves validity:
- **IFSC** `^[A-Z]{4}0[A-Z0-9]{6}$` — structure only; verify the bank/branch via the provider.
- **UPI VPA** `^[\w.\-]{2,256}@[a-zA-Z]{2,64}$` — verify with a name-lookup API before a first payout.
- **IBAN** — structure plus the mod-97 checksum.
- **Card PAN** — Luhn check for typos, and never store it. -> `pii-protection.md`
- **Phone** — E.164 normalized.
- **Account number** — pattern varies by bank; rely on penny-drop/name-match verification, not a regex.

## Common mistakes
- Validating in the controller but calling the service directly from a job with unvalidated data.
- `parseFloat`/`Number()` on an amount, losing precision before any check.
- Accepting an amount as a string and using it in arithmetic without conversion to an exact type.
- Allowing `additionalProperties`, enabling mass assignment. -> `api-security.md`
- Checking balance outside the transaction that performs the debit — a validation that is already stale.
- Treating a successful regex on an IFSC/VPA as proof the account exists.
- Unbounded date ranges on a statement endpoint, producing a 10-million-row export.
- Trusting a `Content-Type` header or a file extension for uploads.
- Localized number input (`1.234,56`) parsed with a locale-naive parser.

## Review checklist
- [ ] Every entry point schema-validated, unknown fields rejected
- [ ] Amounts: exact type, positive, bounded, correct precision, currency allowlisted
- [ ] Business validity checked server-side and, where it guards money, inside the transaction
- [ ] Inputs normalized before comparison and storage
- [ ] All lengths, sizes, ranges and depths bounded
- [ ] Queue consumers, webhooks, imports and admin paths validated too
- [ ] Format checks not mistaken for existence checks
- [ ] Error responses list field errors without leaking internals
