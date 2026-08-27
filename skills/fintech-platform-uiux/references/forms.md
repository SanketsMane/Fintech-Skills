# Forms

## Purpose
Structure financial forms so users complete them correctly the first time.

## Principles
- Every field is a chance to make a mistake. The best field is the one you removed.
- Group by meaning, not by data type. Users think in tasks, not in database columns.
- The form should make the correct answer obvious and the wrong answer hard.

## Rules

1. **One column.** Multi-column forms break scanning and are unusable on mobile.
2. **Labels above fields**, always visible. Placeholders are hints, never labels — they disappear exactly when the user needs them.
3. **Group related fields** with headings and spacing; 3–6 fields per group.
4. **Mark optional fields**, not required ones, when most are required (and vice versa). Be consistent.
5. **Helper text before the error**: tell the user the format upfront rather than rejecting them afterwards ("IFSC is 11 characters, e.g. HDFC0001234").
6. **Correct input types and modes**: `inputmode="decimal"` for amounts, `numeric` for OTP, `email`, `tel`. This changes the mobile keyboard and is a large usability win.
7. **Autocomplete attributes** on name, email, phone, address, card and one-time codes.
8. **Progressive disclosure**: show fields only when relevant (bank fields after selecting bank transfer).
9. **Preserve input.** Never clear a form on a validation error, a navigation, or a session refresh.
10. **The submit button states the action**: "Add beneficiary", "Send ₹1,250.00" — never "Submit".
11. **Disable submit only while submitting**, not to enforce validation — a permanently disabled button with no explanation is a dead end. Let the user submit and show them what is wrong.
12. **Long forms show progress and save drafts.**

## Financial field patterns

| Field | Treatment |
| --- | --- |
| **Amount** | Large input, currency prefix fixed, `inputmode="decimal"`, thousands grouping as typed, available balance shown, min/max stated. -> `inputs.md` |
| **OTP** | Six boxes or one field, numeric, autofill, countdown, paste support |
| **Bank account** | Entered twice or verified by name lookup; digits only; masked in review |
| **IFSC** | Uppercase, 11 chars, format hint, bank/branch name shown once resolved |
| **UPI VPA** | `name@bank` format hint, verify-name button, show the resolved name |
| **IBAN** | Grouped display, checksum-validated, country-aware |
| **Card** | Grouped digits, brand detection, Luhn check for typos, hosted fields where PCI scope matters |
| **PAN / national id** | Format hint, uppercase, masked after entry |
| **Phone** | Country selector, E.164 normalization, format as typed |
| **Address** | Postal-code lookup where available to prefill city/state |
| **Date of birth** | Three fields or a date picker with a sensible default year range — never a picker that starts at today |

## Verification-before-submission
For any field that identifies a payment destination, verify it *before* the user submits, and show what you resolved:
```
  Account number   1234567890
  IFSC             HDFC0001234    HDFC Bank, Andheri West
  [ Verify account ]
  ✓ Account belongs to PRIYA SHARMA
     Is this correct?  [ Yes, continue ]  [ No, edit ]
```
This single pattern prevents most wrong-recipient transfers.

## Validation timing
-> `form-validation.md`. In short: validate on blur, re-validate live only after a field has errored, never on the first keystroke, and always again on submit.

## Common mistakes
- Placeholder-only labels.
- Two-column layouts that collapse badly on mobile.
- Clearing the form on a server error, losing everything the user typed.
- Submit disabled with no indication of what is missing.
- Wrong keyboard on a mobile amount field (alphabetic instead of numeric).
- Requiring the account number twice *and* offering copy-paste, which defeats the purpose (block paste in the confirm field, or use name verification instead).
- Date-of-birth picker opening at the current month.
- Address fields with no postal lookup, in a country where it is standard.
- Validation errors appearing above the fold while the failing field is below it — always scroll to and focus the first error.

## Review checklist
- [ ] Single column; visible labels; logical grouping
- [ ] Correct input types, modes and autocomplete attributes
- [ ] Helper text sets expectations before errors occur
- [ ] Destination fields verified with a resolved name before submission
- [ ] Input preserved across errors and navigation
- [ ] Submit button names the action and is disabled only while submitting
- [ ] First error focused and scrolled into view
- [ ] Long forms save progress
