# Micro-interactions

## Purpose
The small feedback details that make an interface feel responsive and reliable — and, in a financial product, that confirm an action registered.

## The principle
**Every user action gets immediate acknowledgement**, within ~100ms, even if the result takes seconds. Silence after a tap is what makes users tap again — and on a payment screen, that is a duplicate transaction.

## The essential set

| Interaction | Feedback |
| --- | --- |
| Button press | Immediate visual state change (scale 0.98, colour shift) within 100ms |
| Submit | Button becomes a spinner in place, width preserved, disabled |
| Copy reference | Icon changes to a check for ~1.5s, plus a brief toast |
| Field focus | Border colour + visible focus ring |
| Field valid (on blur) | Subtle check, only where valuable (account number verified) |
| Field error | Message appears below; a single small shake is acceptable |
| Toggle | Animated thumb movement, immediate state change |
| Pull to refresh | Indicator follows the finger, then spins, then settles |
| List row press | Background tint / ripple |
| Swipe action | Row follows the finger with resistance at the threshold |
| Status change | Badge crossfades to the new status |
| Balance update | Brief highlight of the changed value |
| Amount entry | Grouping separators appear as the user types |

## Rules

1. **Acknowledge within 100ms.** Optimistic *visual* feedback (the button looks pressed) is always correct; optimistic *data* is not. -> `loading.md`
2. **Feedback in place.** The spinner belongs in the button that was pressed, not at the top of the page.
3. **Haptics sparingly and meaningfully** (mobile): light impact on confirmation, success notification haptic on a completed transaction, error haptic on failure. Never on every tap; respect the OS haptics setting.
4. **Never animate a success state before the server confirms.** -> `success-states.md`
5. **Copy actions must confirm** — a reference id copied with no feedback leaves users copying repeatedly.
6. **Disabled states explain themselves** on interaction attempt, rather than doing nothing. -> `permission-states.md`
7. **Hover is a desktop enhancement, never a requirement.** -> `responsive-design.md`
8. **Respect reduced motion** — swap movement for an instant state change. -> `motion.md`
9. **Do not over-animate validation.** Live validation feedback on every keystroke is noise; validate on blur. -> `form-validation.md`
10. **Keep interactions consistent** — the same action feels the same everywhere in the product.

## Fintech-specific details worth building
- **Amount input formatting as typed**, with the cursor position preserved (a common bug: the cursor jumps to the end when separators are inserted).
- **Copy buttons on every reference id**, with confirmation.
- **Balance reveal toggle** with a smooth mask transition.
- **"Verified" checkmark** appearing next to a beneficiary after a name lookup succeeds — a meaningful, reassuring moment.
- **Progressive disclosure** of fee breakdown: a tap expands the itemization inline rather than opening a dialog.
- **Long-press on a transaction row** for quick actions (copy reference, report an issue, repeat payment).

## Common mistakes
- No press feedback, so users tap twice.
- Global loading overlay instead of in-place feedback.
- Copy with no confirmation.
- Haptics on every interaction, which users then disable entirely.
- Success haptic and checkmark on a pending payment.
- Amount field cursor jumping to the end while typing.
- Shake animation on every keystroke during live validation.
- Disabled button that does nothing at all on tap, with no explanation.
- Hover-only row actions, invisible on touch.
- Inconsistent feedback: ripple in one list, nothing in another.

## Review checklist
- [ ] Every action acknowledged within ~100ms
- [ ] Feedback appears in place, on the element acted upon
- [ ] Submit state prevents double-tap and preserves layout
- [ ] Copy actions confirm visibly
- [ ] Haptics meaningful and sparing; OS setting respected
- [ ] No success feedback before terminal confirmation
- [ ] Amount input formatting preserves cursor position
- [ ] Disabled states explain themselves
- [ ] Consistent across the product; reduced motion respected
