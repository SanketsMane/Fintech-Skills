# Toasts and Inline Feedback

## Purpose
Confirm that something happened, without interrupting — and know when a toast is the wrong tool entirely.

## The rule that matters most
**Never let a toast be the only record of a financial outcome.** A toast disappears; a payment confirmation must be recoverable. Toasts confirm small, reversible, non-financial actions.

## When to use a toast
- Copied to clipboard.
- Filter applied, view saved, preference changed.
- Non-critical background success ("Statement is being generated — we'll notify you").
- Recoverable action with an undo ("Beneficiary nickname updated · Undo").

## When not to use a toast
- Payment, transfer, refund or payout results — use a result screen or a persistent status. -> `success-states.md`
- Errors that need action — use an inline error or a dialog. -> `error-states.md`
- Anything the user may need to reference later.
- Anything with a reference id worth keeping.
- Validation errors — those belong next to the field.

## Rules

1. **Duration by importance**: informational 3–4s, with-action 6–8s, error 8s or until dismissed. Never auto-dismiss something requiring a decision.
2. **One at a time**, queued — never a stack of five obscuring the screen.
3. **Position consistently**: bottom-centre or bottom-left on desktop, top or bottom on mobile above the safe area. Never over the primary action.
4. **Dismissible** by swipe or a close control.
5. **Announced to assistive technology** via a live region (`polite` for info, `assertive` for errors). -> `accessibility.md`
6. **Do not block interaction** with the content behind.
7. **Pause the timer on hover/focus** so a user reading it does not lose it.
8. **Include an action when one is obvious** — Undo, View, Retry — and make the action target large enough to hit.

## Inline feedback (usually better)
| Situation | Best feedback |
| --- | --- |
| Field validation | Inline, below the field, on blur |
| Form submission failure | Inline alert at the top of the form, focused |
| Row action succeeded | Row state changes in place |
| Payment result | Dedicated result screen |
| Background job started | Inline banner with progress |
| Connection lost | Persistent banner, not a toast. -> `offline.md` |

Changing the UI to reflect the new state is stronger than announcing it. If a beneficiary is deleted, remove the row — a toast on top of an unchanged list is confusing.

## Anatomy
```
┌────────────────────────────────────────────┐
│ ✓  Reference copied                    ✕   │
└────────────────────────────────────────────┘

┌────────────────────────────────────────────┐
│ ✓  Nickname updated              Undo  ✕   │
└────────────────────────────────────────────┘
```
Short, specific, and in the user's language. Never "Success!" alone.

## Common mistakes
- "Payment successful" as a 3-second toast, with no record afterwards.
- Toast stack covering the submit button.
- Error toast that vanishes before the user finishes reading it.
- Toast that says "Error" with no detail and no action.
- Toast instead of an inline field error, so the user does not know which field is wrong.
- Toast not announced to screen readers.
- Toast under the mobile safe area or behind the keyboard.
- "Undo" offered for something that cannot actually be undone.

## Review checklist
- [ ] No financial outcome communicated by toast alone
- [ ] Duration appropriate; errors persist or require dismissal
- [ ] One at a time, queued, dismissible, non-blocking
- [ ] Consistent position, clear of primary actions and safe areas
- [ ] Announced via live regions
- [ ] Timer pauses on hover/focus
- [ ] Actions offered are genuinely available
- [ ] Inline feedback used where it is stronger
