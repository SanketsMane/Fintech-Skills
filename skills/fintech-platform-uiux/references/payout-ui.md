# Payout / Withdrawal UI

## Purpose
Let a user move money out safely. Payouts are usually irreversible, so the interface must make the wrong destination or the wrong amount very hard to submit.

## Rules

1. **Three-step flow, always**: destination → amount → review. Never a single screen with a submit button.
2. **The review step shows the destination in full detail** — beneficiary name, bank, masked account, and the amount, fee and net. The user must be able to catch a wrong recipient here.
3. **The button states the action and amount**: "Withdraw ₹1,250.00".
4. **Show the net the recipient receives**, not just the amount debited, whenever a fee applies.
5. **Show limits and the remaining allowance** before the user types an amount, not as an error after.
6. **Available balance is shown live** on the amount screen, with a "use max" that accounts for the fee.
7. **Step-up authentication before submission** for payouts and for adding a beneficiary — this friction reads as protection. -> `authentication-ui.md`
8. **New beneficiary + first payout**: state the cooling-off or verification requirement upfront, not after submission.
9. **After submission, show processing with an expected completion time** and an explicit "do not retry".
10. **Cancellation only while genuinely possible**, with the window stated. If it cannot be cancelled, say so on the review screen *before* the user commits.

## Screens

**Destination**
```
  Withdraw to
  ● HDFC Bank ••••4321      Priya Sharma        Verified ✓
  ○ ICICI Bank ••••8890     Priya Sharma        Verified ✓
  + Add a new bank account
     New accounts can be used after a 30-minute security hold.
```

**Amount**
```
  Available ₹12,450.00
  ┌──────────────────────────┐
  │  ₹  1,250.00             │   [Use max: ₹12,440.00]
  └──────────────────────────┘
  Min ₹100 · Max ₹50,000 per transaction
  Remaining today: ₹48,750 of ₹50,000
```

**Review**
```
  Withdraw to
    Priya Sharma
    HDFC Bank ••••4321 · IFSC HDFC0001234

  Amount                  ₹1,250.00
  Processing fee              ₹5.00
  ──────────────────────────────────
  Priya will receive      ₹1,245.00

  Arrives              Usually within 2 hours
  This cannot be cancelled once submitted.

  [       Withdraw ₹1,250.00       ]
```

**Submitted**
```
  ⏳ Withdrawal processing
     ₹1,250.00 to HDFC ••••4321
     Expected by 11:30 today. We'll notify you.
     Do not submit this again.
     Reference PYT-4471-Q
  [ Track status ]   [ Done ]
```

## Beneficiary management
- Add flow: account number entered twice (or verified by name lookup), IFSC/IBAN validated structurally and then verified with the provider, name shown back from verification for confirmation.
- Show the verified name from the bank — this is the single strongest protection against wrong-recipient errors.
- Nickname optional and clearly secondary to the verified name.
- Deleting a beneficiary is a destructive action with confirmation. -> `destructive-actions.md`
- Show when a beneficiary was added and last used.

## Failure and pending states
- **Failed**: state whether the money is back in the wallet (it should be) and why it failed, in plain language.
- **Pending beyond the estimate**: proactively show a message rather than leaving the user to wonder; give a support path with the reference.
- **Partially processed batches** (bulk payouts): show per-row status, never a single aggregate success.

## Common mistakes
- Single-screen withdrawal with the amount and a submit button.
- Fee revealed only after submission, so the recipient gets less than expected.
- Limits shown as an error after typing the amount.
- "Use max" that ignores the fee and then fails validation.
- No verified beneficiary name shown, so a digit error sends money to a stranger.
- Cancellation offered where it is impossible.
- No expected arrival time, generating support contacts.
- Success screen on submission rather than on settlement.
- Bulk payout showing "success" when 3 of 40 rows failed.

## Review checklist
- [ ] Three-step flow with a full review before commitment
- [ ] Beneficiary shown with verified name and masked account
- [ ] Fee and net-to-recipient itemized
- [ ] Limits and remaining allowance shown before entry; "use max" fee-aware
- [ ] Step-up auth before submission
- [ ] Irreversibility stated before the action
- [ ] Processing state with expected time and a do-not-retry instruction
- [ ] Failure states clarify where the money is
- [ ] Bulk operations report per-item outcomes
