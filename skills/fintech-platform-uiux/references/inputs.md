# Inputs

## Purpose
Specialized input behaviour for financial fields, where a wrong character costs money.

## General rules
1. Visible label above; helper text below; error replaces helper text.
2. Correct `type`, `inputmode` and `autocomplete` on every field.
3. Clear focus state with a visible ring meeting 3:1 contrast.
4. Minimum height 44–48px; comfortable internal padding.
5. Never clear a field on error.
6. Paste allowed everywhere except deliberate confirmation fields.
7. Format as the user types where it aids reading (amounts, card numbers, phone) — but store and submit the raw value.

## Amount input
The most important input in the product.
```
  Available ₹12,450.00
  ┌──────────────────────────────┐
  │ ₹   1,250.00                 │   [Use max]
  └──────────────────────────────┘
  Min ₹100 · Max ₹50,000 per transaction
```
- Currency symbol as a fixed prefix, not typed by the user.
- `inputmode="decimal"`; on mobile this must produce a numeric keypad with a decimal separator.
- Group thousands as typed, per locale (Indian grouping differs).
- Restrict to the currency's decimal places; block a third decimal rather than rounding it silently.
- Reject or ignore: letters, multiple decimal points, leading zeros beyond one, negative signs (direction is chosen elsewhere).
- Show available balance and limits **before** entry.
- "Use max" must account for fees so it never fails validation.
- Never use a native number spinner (`type="number"`) for money — scroll-wheel changes and locale parsing make it dangerous.

## OTP input
- Six separate boxes or one field with `autocomplete="one-time-code"` (iOS/Android autofill).
- `inputmode="numeric"`, auto-advance, backspace moves back, paste fills all boxes.
- Auto-submit on completion; show a spinner in place of the boxes.
- Visible countdown to resend; resend disabled until genuinely available.
- On failure, keep the digits visible so the user can see what they typed, and say how many attempts remain.

## Bank / account fields
| Field | Behaviour |
| --- | --- |
| **Account number** | Digits only, no spaces, masked in review; confirm by re-entry (paste blocked) or by name verification |
| **IFSC** | Force uppercase, 11 characters, `^[A-Z]{4}0[A-Z0-9]{6}$`, resolve and display bank + branch |
| **UPI VPA** | `name@bank`, lowercase, verify and display the resolved name |
| **IBAN** | Grouped display in fours, mod-97 checksum, country-aware length |
| **SWIFT/BIC** | Uppercase, 8 or 11 characters |
| **Card number** | Grouped by brand (4-4-4-4 / 4-6-5 for Amex), brand icon inline, Luhn check for typos only |
| **CVV** | 3–4 digits, masked, never stored, never in analytics or replay |
| **Expiry** | MM/YY with auto-slash, reject past dates |

Always show the **resolved name** from verification before allowing submission. That is the strongest protection against sending money to the wrong person. -> `forms.md`

## Masked and sensitive inputs
- Mask on blur for identity numbers; allow a deliberate reveal.
- `autocomplete="off"` only where genuinely appropriate — disabling autofill on address fields hurts more than it helps.
- Exclude sensitive fields from session replay and analytics. -> `../../fintech-engineer/references/pii-protection.md`

## Select / dropdown
- Native select on mobile; custom only when it adds real value (search, rich rows).
- Searchable when more than ~10 options (bank lists, currencies, countries).
- Show the selected value fully; never truncate a bank name to ambiguity.
- Grouped options with headers for long lists.

## Date input
- Range pickers with presets for financial data. -> `filters.md`
- Prevent invalid ranges at input.
- For date of birth, default the picker to a sensible year, never today.
- Timezone displayed where cutoffs matter.

## Common mistakes
- `type="number"` for money, so a scroll wheel changes the amount.
- Alphabetic keyboard on a mobile amount field.
- OTP field that clears entirely on one wrong digit.
- Blocking paste on a reference-id field where users always paste.
- Allowing paste on an account-number confirmation field, defeating its purpose.
- Formatting the amount but submitting the formatted string with separators.
- Third decimal place silently rounded rather than blocked.
- No available-balance or limit context until after an error.
- CVV captured by session replay.

## Review checklist
- [ ] Amount input: prefix, decimal keypad, locale grouping, precision enforced, balance and limits visible, fee-aware max
- [ ] OTP: autofill, paste, auto-advance, countdown, attempts remaining
- [ ] Bank fields validated structurally and verified with a resolved name
- [ ] Sensitive fields masked and excluded from replay/analytics
- [ ] Correct type/inputmode/autocomplete on every field
- [ ] Raw values submitted, not formatted strings
- [ ] Focus states visible and contrast-compliant
- [ ] No field clears on error
