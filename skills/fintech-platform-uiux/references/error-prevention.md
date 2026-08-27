# Error Prevention

## Purpose
Design so the expensive mistakes cannot be made — better than handling them well after the fact.

## The hierarchy
```
1. Make the error impossible        (constrain the input, remove the option)
2. Make the error obvious           (show the consequence before commitment)
3. Make the error recoverable       (undo, cancellation window)
4. Handle the error gracefully      (clear message, path forward)
```
Always try level 1 first. Most fintech UIs jump straight to level 4.

## The expensive mistakes to prevent
| Mistake | Prevention |
| --- | --- |
| Money to the wrong person | Verify the account and show the **bank-verified name** before confirmation |
| Wrong amount | Review step showing the amount in words or emphasized; unusual-amount warning |
| Duplicate payment | Disabled button + server idempotency + "you paid this person ₹X 2 minutes ago" warning |
| Wrong currency | Currency fixed per wallet; explicit selector, never inferred |
| Wrong source account | Source shown on the review step |
| Wrong beneficiary from a list | Show account suffix and verified name in the list, not just a nickname |
| Overdraft / insufficient funds | Show available balance at entry, validate live, offer "use max" |
| Limit breach | Show the limit and usage before entry |
| Losing form input | Autosave drafts; preserve on error and navigation |
| Accidental destructive action | Confirmation with consequences; separation from safe actions |
| Sending during a scam | Warning for new beneficiaries and unusual patterns |

## Rules

1. **Constrain inputs rather than validating them.** A currency selector cannot produce an invalid currency; a free-text field can.
2. **Verify destinations, do not just format-check them.** A valid IFSC with the wrong account number sends money to a stranger. Show the resolved name. -> `forms.md`
3. **Show consequences before the action**, in the same view: fee, net, timing, irreversibility. -> `confirmation.md`
4. **Warn on unusual patterns** without blocking: "This is 8× your usual transfer to this person", "You paid this merchant ₹1,250 two minutes ago — pay again?".
5. **Default to the safe option.** Cancel focused, not confirm. Smallest scope selected, not "all".
6. **Prevent impossible states in the UI**: do not offer "Cancel" on a settled transaction, or "Retry" on one whose outcome is unknown.
7. **Sensible defaults** reduce error: the most-used beneficiary first, the last-used method preselected (but never a method with a surprise fee).
8. **Confirm-by-re-entry only where it works**: an account number typed twice with paste blocked in the second field. Where name verification is available, prefer it — it catches more errors with less friction.
9. **Undo where the operation genuinely allows it**, with the window clearly stated.
10. **Autosave drafts** on any form longer than a few fields.

## Warning patterns (non-blocking, well-placed)
```
  ⚠ You sent ₹1,250.00 to Priya Sharma 2 minutes ago.
     Is this a second payment?
     [ Yes, continue ]   [ Cancel ]
```
```
  ⚠ First transfer to this account
     Double-check the name and account number. Transfers cannot
     be reversed once sent.
     Account holder: PRIYA SHARMA (from HDFC Bank)
```
Warnings must be specific and rare. A warning on every transaction is ignored within a week.

## Common mistakes
- Format validation mistaken for correctness — a valid-looking IFSC with a wrong account number.
- Beneficiary list showing only nicknames, so "Priya" and "Priya 2" are indistinguishable.
- No duplicate-payment detection, so a double-tap or an impatient user pays twice.
- Fee revealed after the action.
- Confirm focused by default in a destructive dialog.
- "Are you sure?" as the only prevention on an irreversible transfer.
- Form input lost on a validation error.
- Warnings on everything, training users to dismiss them.
- Offering actions that the state does not actually allow.

## Review checklist
- [ ] Inputs constrained rather than free-form where possible
- [ ] Payment destinations verified with a displayed resolved name
- [ ] Consequences (fee, net, timing, irreversibility) shown before commitment
- [ ] Duplicate-payment detection and warning
- [ ] Unusual-amount and first-time-recipient warnings, used sparingly
- [ ] Safe option defaulted and focused
- [ ] Impossible actions never offered
- [ ] Drafts autosaved; input preserved on error
- [ ] Undo provided where genuinely possible, with the window stated
