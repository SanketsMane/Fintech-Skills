# Form Validation

## Purpose
Tell users about problems at the right moment, in the right place, with the information needed to fix them.

## Timing — the rule that matters most
| Moment | Validate |
| --- | --- |
| While typing, first attempt | **No** — it is hostile to be told "invalid email" at `p@` |
| On blur | **Yes** — the natural moment; the user has finished |
| While typing, after the field has already errored | **Yes** — so they see the error clear as they fix it |
| On submit | **Yes, everything** — including cross-field and server rules |
| From the server | **Always** — client validation is UX only |

Exceptions where live feedback helps: password strength, amount against available balance, character counters, and format masks that guide (card grouping, phone formatting).

## Rules

1. **Errors appear at the field**, below it, in text — never only as a colour, never only as a toast. -> `toast.md`
2. **Say what is wrong and how to fix it**: "IFSC must be 11 characters, like HDFC0001234" — not "Invalid IFSC".
3. **Never clear the field on error.** The user's input is preserved so they can correct it.
4. **Show all errors on submit**, not one at a time; focus and scroll to the first.
5. **Errors are announced** to assistive technology with `aria-invalid` and `aria-describedby`. -> `accessibility.md`
6. **Clear the error as soon as it is resolved**, not on the next submit.
7. **Helper text before the error** — set the expectation upfront so the error never occurs. -> `forms.md`
8. **Server errors map to fields** where possible; a global "validation failed" is a failure of the API contract, not just the UI.
9. **Cross-field validation** at submit (amount ≤ balance, date range valid, confirmation matches).
10. **Never trust client validation for anything that matters.** The server validates independently. -> `../../fintech-engineer/references/input-validation.md`

## Financial validation messages

```
Amount
  empty        "Enter an amount"
  zero         "Amount must be more than ₹0.00"
  below min    "Minimum transfer is ₹100.00"
  above max    "Maximum per transfer is ₹50,000.00"
  > balance    "You have ₹980.00 available. ₹500.00 is on hold." [ Add money ]
  > limit      "This exceeds your daily limit of ₹50,000 (₹48,750 used). Resets 12:00 AM IST."
  precision    "Amount can have at most 2 decimal places"

IFSC          "IFSC must be 11 characters, like HDFC0001234"
              "We couldn't find this IFSC. Check it with your bank."
Account no.   "Account number should be 9–18 digits"
              "The account numbers don't match"
UPI VPA       "Enter a UPI ID like name@bank"
              "We couldn't verify this UPI ID. Check and try again."
Card          "Check the card number"           (never "invalid card")
              "Enter the expiry as MM/YY"
              "This card has expired"
OTP           "Enter the 6-digit code"
              "That code isn't right. 2 attempts remaining."
              "That code has expired." [ Send a new code ]
```
Note the tone: no blame, specific, and where possible with the fix or a next action attached.

## Amount validation specifics
- Validate against **available** balance, not total, and say why if they differ.
- Validate limits **before** the user finishes typing where the limit is known — showing "Max ₹50,000" upfront prevents the error entirely.
- Re-validate on submit, because balance and limits can change between typing and submitting.
- The server re-validates inside the transaction; the client check is a courtesy. -> `../../fintech-engineer/references/race-conditions.md`

## Visual treatment
```
  Amount
  ┌────────────────────────────┐
  │ ₹  75,000.00               │   ← error border colour + icon
  └────────────────────────────┘
  ⚠ Maximum per transfer is ₹50,000.00
```
Border colour + icon + text. Never colour alone. Keep the helper text position so the layout does not shift when the error appears.

## Common mistakes
- Validating on every keystroke from the first character.
- "Invalid input" with no indication of which field or why.
- Field cleared on error, forcing complete re-entry.
- Error only as a red border.
- Error message appearing above the fold while the failing field is below it, with no scroll.
- Client-side-only validation, with the server accepting anything.
- Error not clearing until the next submit.
- Layout jumping as error text appears and disappears.
- Blocking submit entirely with a disabled button and no explanation. -> `buttons.md`
- Validating an account number's format and calling it verified.

## Review checklist
- [ ] Validate on blur; live only after a field has errored
- [ ] Errors at the field, in text, with border + icon
- [ ] Messages state the problem and the fix, without blame
- [ ] Input never cleared; errors clear on resolution
- [ ] All errors shown on submit; first error focused and scrolled to
- [ ] Announced to assistive technology
- [ ] Amount validated against available balance and limits, with context
- [ ] Server-side validation independent and authoritative
- [ ] No layout shift when errors appear
