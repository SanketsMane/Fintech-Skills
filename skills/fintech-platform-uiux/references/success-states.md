# Success States

## Purpose
Confirm a completed financial action in a way the user can trust, verify and keep.

## The rule
**Only show success when the operation has reached a terminal successful state on the server.** Request accepted ≠ money moved. If the transaction is processing, show processing. -> `loading.md`, `transaction-ui.md`

## What a money success screen must contain
1. The **outcome**, unambiguously: "Payment successful", "₹1,250.00 sent".
2. The **amount and counterparty**.
3. The **timestamp**.
4. The **reference id**, copyable.
5. The **resulting balance**, where relevant.
6. A **receipt** action (download/share) for anything the user may need later.
7. The **next action** — done, view details, make another.

```
        ✓
   ₹1,250.00 sent to Priya Sharma

   From          Wallet (Available)
   Fee           ₹0.00
   Completed     14 Mar 2026, 09:21 IST
   Reference     TXN-8842-K            [copy]
   New balance   ₹11,200.00

   [ Share receipt ]     [ Done ]
```

## Rules

1. **Success is a screen or a persistent state, never only a toast.** The user must be able to return to it. -> `toast.md`
2. **Celebration is proportionate.** A subtle checkmark and a short animation are appropriate; confetti on every payment is not, and confetti on a pending payment is a defect.
3. **Never animate success before the terminal state.**
4. **Provide the receipt** — share or download — for payments, transfers, payouts and refunds.
5. **Show the new balance** when the user's balance changed; it closes the loop and prevents a "did it work?" check.
6. **Offer the natural next action**, not just "Done": "Send to someone else", "Back to transactions".
7. **The success record must remain reachable** in the transaction list with identical details.
8. **Announce success to assistive technology** and move focus to the confirmation heading.
9. **Back from success must not return to the confirm screen.** Replace the history entry. -> `navigation.md`

## Partial success
Batch operations rarely fully succeed. Never show a single "Success" for a partial outcome:
```
  Bulk payout complete — 37 of 40 succeeded

  ✓ 37 payouts sent            ₹3,70,000.00
  ✗ 3 failed                     ₹30,000.00   [ View and retry ]

  Failed amounts have been returned to your wallet.
```

## Delayed success
For asynchronous operations that complete later, the "success" at submission time is an acceptance, and must be worded as such:
```
  ⏳ Withdrawal submitted
     ₹5,000.00 to HDFC ••••4321
     Expected by 13:00 today. We'll notify you when it's complete.
     Reference PYT-4471-Q
     [ Track status ]  [ Done ]
```
When it actually completes, notify and update the record. -> `notifications.md`

## Common mistakes
- Success screen on API acceptance while the payout is still processing.
- Confetti and a green tick on a pending transaction.
- Toast-only confirmation with no recoverable record.
- No reference id, so the user cannot follow up.
- No receipt for a payment the user needs for expenses.
- Balance not updated on the screen, prompting a manual refresh.
- Back button returning to the armed confirm screen.
- "Success" for a batch where three items failed.
- Success not announced to screen readers.

## Review checklist
- [ ] Shown only on terminal success; acceptance worded as acceptance
- [ ] Amount, counterparty, timestamp, reference and new balance present
- [ ] Receipt available where relevant
- [ ] Persistent record; reachable from the transaction list
- [ ] Celebration proportionate and never premature
- [ ] Natural next action offered
- [ ] Back does not return to a live confirm screen
- [ ] Partial success reported honestly with per-item detail
- [ ] Announced to assistive technology
