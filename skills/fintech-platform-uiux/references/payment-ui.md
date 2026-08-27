# Payment / Checkout UI

## Purpose
Take a payment with the fewest opportunities for the user to make a mistake, and with total clarity about what is being charged.

## Flow

```
Amount/cart  →  Method  →  Review  →  Authenticate  →  Result
                             ↑ the last chance to catch an error
```
Never merge Review into Method. The review step is where the user checks the recipient and the total; removing it to "reduce friction" reliably increases failed and disputed payments.

## Rules

1. **Total, itemized, before the pay button** — amount, fees, taxes, discounts, and the final figure emphasized.
2. **The pay button states the amount**: "Pay ₹1,250.00", never "Continue" or "Submit".
3. **One-tap protection**: disable the button immediately on press, show an in-button spinner, and make the request idempotent server-side. The UI guard is convenience; the server guard is correctness. -> `../../fintech-engineer/references/idempotency.md`
4. **Never optimistically show success.** Show processing until the server confirms a terminal state. -> `loading.md`
5. **Method selection shows what matters**: last four digits, brand/bank, and any method-specific fee or limitation. Remember the last used method, but never pre-select a method with a fee without showing it.
6. **Redirects and app switches (3DS, UPI intent, netbanking) are explained before they happen** — "You'll be taken to your bank to approve" — and the return is handled including the user coming back without completing.
7. **Handle the user leaving.** If they background the app or close the tab mid-payment, the next open must show the true state, never a stale "processing" that is actually complete.
8. **Timeouts communicated with a countdown** where the provider imposes one (UPI collect requests, session windows).
9. **Failure is specific and actionable**: declined vs network vs limit vs expired card. Never "payment failed" alone.
10. **Saved instruments**: masked, with brand and expiry, deletable, and never auto-charged without an explicit mandate the user can see and revoke.

## Screens

**Review**
```
  Paying                 Acme Store
  Amount                 ₹1,250.00
  Convenience fee           ₹10.00
  GST                        ₹1.80
  ──────────────────────────────────
  Total                  ₹1,261.80
  Paying with            HDFC •••• 4321   [Change]

  [        Pay ₹1,261.80         ]
  Your card details are never stored on our servers.
```

**Processing**
```
        [ spinner ]
     Confirming with your bank
     This can take up to 30 seconds.
     Please don't close this screen or press back.
     Reference TXN-8842-K
```
Block back navigation (or confirm it) during this window. Never show a cancel button that does not actually cancel.

**Result — success**
```
     ✓  Payment successful
        ₹1,261.80 paid to Acme Store
        14 Mar, 09:21 · TXN-8842-K
     [ Download receipt ]  [ Done ]
```

**Result — pending (a real and common outcome)**
```
     ⏳ Payment processing
        We're confirming this with your bank. We'll notify you within 30 minutes.
        Do not retry this payment.
        ₹1,261.80 · TXN-8842-K
     [ Track status ]  [ Done ]
```

## Card and instrument input
- Number formatted in groups with the brand detected inline; Luhn-checked client-side for typos (never as validation of validity).
- Expiry and CVV on one row; CVV help explaining where it is.
- Never store or log card data client-side; never place it in analytics, session replay or crash reports. -> `../../fintech-engineer/references/pii-protection.md`
- Use the provider's hosted fields/SDK where PCI scope matters.
- `autocomplete="cc-number"`, `cc-exp`, `cc-csc` and `inputmode="numeric"`.

## Common mistakes
- "Continue" instead of the amount on the pay button.
- Fees revealed only on the receipt.
- Success screen shown on request acceptance rather than terminal confirmation.
- Double-tap creating two payments because only the UI was guarded.
- Back button during processing returning to a live pay screen.
- Redirect to a bank page with no warning, so the user thinks the app crashed.
- Generic "Payment failed" for a limit breach the user could fix in ten seconds.
- Saved card auto-charged without a visible mandate.
- Session replay capturing the CVV field.

## Review checklist
- [ ] Itemized total before the action; button states the amount
- [ ] Double-submit prevented in UI and enforced server-side
- [ ] No optimistic success; processing state real and blocking
- [ ] Redirect/app-switch explained and return handled, including abandonment
- [ ] Pending outcome designed and clearly non-retryable
- [ ] Failure reasons specific and actionable
- [ ] Instruments masked; no card data logged or captured
- [ ] Back/close during processing handled safely
