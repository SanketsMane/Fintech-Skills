# Destructive Actions

## Purpose
Make irreversible and damaging actions hard to trigger accidentally, and easy to understand before committing.

## Classify first
| Class | Examples | Treatment |
| --- | --- | --- |
| **Reversible** | Archive, hide, mark read, remove a filter | Do it, offer Undo |
| **Recoverable with effort** | Delete a beneficiary, revoke a session, cancel a scheduled payment | Confirm with consequences |
| **Irreversible** | Send money, payout, close account, delete data, revoke API key | Confirm with detail + step-up where money is involved |
| **Catastrophic** | Close account with a balance, delete all data, disable 2FA | Typed confirmation + cooling-off + notification |

Prefer moving an action *down* this list — soft delete instead of hard delete, schedule with a cancellation window instead of immediate execution.

## Rules

1. **Undo beats confirmation** wherever it is genuinely possible. A 5–10 second undo is less friction and more forgiving than a dialog.
2. **Confirmation must state the consequence**, not ask a vague question. "Delete this beneficiary?" plus "You'll need to add and verify this account again" — not "Are you sure?".
3. **State what is *not* affected** as well: "Past transfers to this account are not affected."
4. **Name the object** in the confirmation: which beneficiary, which key, which account.
5. **The confirm button names the action**: "Delete beneficiary", never "OK" or "Yes".
6. **Destructive styling** (error colour), and **never the default focus**. The safe action is focused by default.
7. **Separate the destructive control** from common controls by position and spacing — never adjacent to the primary action in a row.
8. **Typed confirmation only for catastrophic actions.** Requiring a typed name for every delete trains users to type without reading.
9. **Step-up authentication for anything that moves or exposes money**: payouts, disabling 2FA, changing a payout account, revoking keys.
10. **Notify out-of-band** for security-relevant destructive actions (email/SMS), so an attacker's action is visible to the real user.
11. **Cooling-off periods** for the most damaging actions — account closure, 2FA removal — with a cancellation path.
12. **Never allow a destructive action to be the accidental result of a swipe** without confirmation, and never place it under a common gesture on mobile.

## Patterns

**Recoverable — undo**
```
  ✓ Beneficiary removed                       Undo
```

**Irreversible — confirm with consequence**
```
  Remove this beneficiary?

  Priya Sharma · HDFC Bank ••••4321

  You'll need to add and verify this account again before
  you can send money to it. Past transfers are not affected.

                          [ Cancel ]  [ Remove beneficiary ]
```

**Catastrophic — typed confirmation**
```
  Close your account

  Your balance is ₹12,450.00. Withdraw it before closing —
  we cannot restore a closed account.

  This will:
   · permanently disable your login
   · cancel scheduled transfers
   · keep your transaction records as required by law

  Type CLOSE to confirm
  ┌──────────────┐
  │              │
  └──────────────┘
                          [ Cancel ]  [ Close account ]
```
Block closure entirely while a balance or an in-flight transaction exists — a warning is not enough here.

## Blockers, not warnings
Some destructive actions should be **prevented**, not confirmed:
- Closing an account with a non-zero balance or pending transactions.
- Deleting a beneficiary with an in-flight payout.
- Revoking the last admin's access.
- Disabling 2FA while a high-value transfer is processing.
State the blocker and what must happen first.

## Common mistakes
- "Are you sure?" with no consequence stated.
- Destructive button focused by default, so Enter triggers it.
- Delete adjacent to Save with no separation.
- Swipe-to-delete on a beneficiary list with no confirmation.
- Typed confirmation on routine deletions, training users to ignore it.
- Irreversible action with no out-of-band notification, so account takeover goes unnoticed.
- Allowing account closure with a balance, then having no path to return the money.
- Undo offered for something that cannot be undone.
- Destructive action available to a role that should not have it. -> `../../fintech-engineer/references/authorization.md`

## Review checklist
- [ ] Action classified; moved down the severity list where possible
- [ ] Undo used where genuinely available
- [ ] Confirmation states the specific consequence and what is unaffected
- [ ] Object named; button names the action
- [ ] Destructive styling; safe action default-focused; controls separated
- [ ] Step-up auth for money/security actions
- [ ] Out-of-band notification for security-relevant actions
- [ ] Impossible states blocked rather than warned about
- [ ] Typed confirmation reserved for catastrophic actions
