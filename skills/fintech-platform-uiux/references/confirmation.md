# Confirmation and Review

## Purpose
Give the user one clear, unhurried chance to verify a money movement before it becomes irreversible.

## When a review step is required
- Any transfer or payout to another party.
- Any irreversible action (payout, account closure, beneficiary deletion).
- Any amount above a threshold the product defines.
- The first transaction to a new beneficiary.
- Any action whose parameters the user typed (as opposed to selected).

## When it is not
- Reversible, low-stakes actions (renaming, filtering, marking read).
- Repeated micro-actions where friction outweighs value.
- Adding money to one's own wallet from one's own verified instrument (still show the total, but a separate step may be unnecessary).

## The review screen — what it must show
```
  Review your transfer

  To
    Priya Sharma                      ← the verified name from the bank
    HDFC Bank ••••4321 · IFSC HDFC0001234

  Amount                     ₹1,250.00
  Fee                            ₹5.00
  ─────────────────────────────────────
  Total debited              ₹1,255.00
  Priya will receive         ₹1,250.00

  From      Wallet (Available ₹12,450.00)
  Arrives   Usually within 2 hours
  This cannot be cancelled once sent.

  [       Send ₹1,250.00       ]
          Edit details
```

Requirements:
- The **recipient's verified name** is the most important element — this is what catches a wrong account number.
- **Both figures**: what leaves the sender and what reaches the recipient, when they differ.
- **Irreversibility stated** before the action, never after.
- **The action button states the amount.**
- **An edit path** back to any step without losing data.

## Rules

1. **Never combine entry and confirmation on one screen** for irreversible transfers. The user must see the values presented back to them, not just what they typed.
2. **Present values, do not re-render inputs.** A read-only summary reads differently from an editable field and catches more errors.
3. **The confirm action requires deliberate intent**: a button press, and for high value, a step-up authentication. -> `authentication-ui.md`
4. **No countdown timers, no pressure.** Financial confirmation must never be rushed.
5. **Show the source** (which wallet, which account, which card) — users with multiple sources make this mistake constantly.
6. **State the timing** ("usually within 2 hours") so the user is not surprised by a pending state.
7. **After confirming, disable immediately** and move to a processing state that cannot be re-submitted. -> `buttons.md`
8. **The confirmation content must match the receipt** exactly. If the review said ₹5.00 fee, the receipt must too.
9. **Do not use a modal for a complex review** on mobile; use a full screen. -> `modals.md`
10. **Typed confirmation** (entering an amount or a name) only for genuinely exceptional actions — closing an account, deleting all data. Overusing it trains users to type through warnings. -> `destructive-actions.md`

## Step-up as confirmation
For high-value or high-risk actions, the authentication *is* the confirmation, and must display what is being authorized:
```
  Confirm it's you
  Sending ₹1,25,000.00 to Priya Sharma · HDFC ••••4321
  [ Use Face ID ]     or enter your PIN
```
Never show a bare biometric prompt with no context about what it authorizes.

## Common mistakes
- One screen with an amount field and a "Send" button for an irreversible transfer.
- Review showing the nickname ("Priya") but not the verified bank name, so a wrong account is not caught.
- Fee absent from the review and present on the receipt.
- Irreversibility mentioned only in the failure case.
- "Are you sure?" with no details of what will happen.
- Confirmation modal on mobile that requires scrolling to see the amount.
- Countdown pressure ("confirm within 30s") on a transfer.
- Confirm button that can be pressed twice.
- Editing from review restarting the flow and losing input.

## Review checklist
- [ ] Separate review step for irreversible and typed-parameter actions
- [ ] Verified recipient name displayed prominently
- [ ] Amount, fee, total debited and amount received all shown
- [ ] Source of funds identified
- [ ] Irreversibility and timing stated before the action
- [ ] Button names the action and the amount
- [ ] Step-up authentication shows what it authorizes
- [ ] Edit path preserves entered data
- [ ] Review content matches the receipt exactly
- [ ] Double-submit impossible
