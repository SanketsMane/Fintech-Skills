# Error States and Error Copy

## Purpose
Tell the user what happened, whether their money moved, and what to do next — without technical detail, blame or ambiguity.

## The three questions every financial error must answer
1. **What happened?**
2. **Did my money move?**
3. **What do I do now?**

An error message that answers only the first is incomplete. On a money screen, the second is the one the user cares about most.

## Error taxonomy and treatment

| Type | Placement | Tone | Recovery |
| --- | --- | --- | --- |
| Validation | Inline, at the field | Neutral, specific | Fix the field |
| Authentication | Screen-level | Neutral, generic | Sign in again |
| Authorization | Screen-level | Neutral | Contact support / request access |
| Not found | Screen-level | Neutral | Back to the list |
| Network | Banner or inline | Reassuring | Retry |
| Timeout / unknown outcome | Full state | **Explicitly non-retryable** | Track status |
| Provider error | Full state | Explain in user terms | Retry or alternative method |
| Insufficient balance | Inline at the amount | Neutral, actionable | Add money / reduce amount |
| Limit exceeded | Inline at the amount | Informative | Show the limit and when it resets |
| Transaction failed | Result screen | Clear, states money is safe | Retry or support |
| Maintenance | Full page | Honest, with timing | Wait, with an ETA |
| Server error | Full state | Apologetic, brief | Retry, with a reference |

## Rules

1. **State whether money moved**, in every money-path error. "No money was deducted" is the single most valuable sentence in a fintech UI.
2. **Never expose internals**: no stack traces, no SQL, no provider payloads, no internal codes. Show a correlation/reference id instead. -> `../../fintech-engineer/references/error-handling.md`
3. **Never blame the user.** "That card was declined by your bank" not "You entered an invalid card".
4. **Be specific about the cause** when it is safe to be. "Declined — daily limit reached" is actionable; "Payment failed" is not.
5. **Never suggest retrying an operation whose outcome is unknown.** Say explicitly not to.
6. **Always give a path forward**: a retry, an alternative, or a support route with the reference.
7. **Errors must not destroy input.** Preserve the form. -> `forms.md`
8. **Announce errors to assistive technology** and move focus to the first error.
9. **Distinguish "failed" from "unknown"** in the UI, because the correct user action differs completely.
10. **Consistent placement**: field errors at the field, form errors at the top of the form, screen errors in the content area, connectivity in a banner.

## Copy patterns

```
Insufficient balance
  "You need ₹1,250.00 but have ₹980.00 available.
   ₹500.00 is on hold for a withdrawal in progress."
   [ Add money ]   [ View holds ]

Card declined
  "Your bank declined this payment. This can happen if the card has
   expired, the limit is reached, or online payments are disabled.
   No money was deducted. Reference TXN-8842-K"
   [ Try another method ]   [ Try again ]

Timeout / unknown
  "We couldn't confirm this transfer with your bank.
   Your money is safe. We'll notify you within 30 minutes with the result.
   Please do not try again — reference TXN-8842-K."
   [ Track status ]   [ Done ]

Limit exceeded
  "This exceeds your daily transfer limit of ₹50,000.
   You've used ₹48,750 today. Your limit resets at midnight IST.
   Verifying your identity raises this limit to ₹2,00,000."
   [ Verify identity ]

Network
  "We couldn't reach our servers. Check your connection and try again.
   Nothing was submitted."
   [ Retry ]

Server error
  "Something went wrong on our side. We've been notified.
   Nothing was charged. Reference REQ-9f2c-4a1b"
   [ Try again ]   [ Contact support ]
```

## What not to write
- "Error 500" / "Unexpected error occurred" / "Something went wrong" alone on a payment screen
- "Invalid input" without saying which field or why
- "Please contact support" with no reference and no channel
- "Transaction failed" when the outcome is actually unknown
- "Oops!" or any playful tone on a money failure
- Anything that echoes a provider's raw message

## Common mistakes
- The same generic message for declined, network failure and timeout — three situations needing three different user actions.
- No reference id, so support cannot help.
- Error shown as a toast that disappears. -> `toast.md`
- Form cleared on submission error.
- Retry button on an unknown-outcome transaction, causing a double payment.
- Error state hiding the data that was successfully loaded.
- Screen-reader users never told an error occurred.
- Technical code shown to the user and the useful reference id hidden in the console.

## Review checklist
- [ ] Every money-path error states whether money moved
- [ ] Cause specific and actionable where safe; internals never exposed
- [ ] Reference id shown for support
- [ ] Unknown outcomes explicitly marked non-retryable
- [ ] A path forward always offered
- [ ] Input preserved; focus moved to the first error; announced to AT
- [ ] Placement consistent by error type
- [ ] Tone neutral, never blaming, never playful
