# Buttons

## Purpose
Make the right action obvious and the wrong action hard, especially when the action moves money.

## Hierarchy — one primary per screen

| Variant | Use | Appearance |
| --- | --- | --- |
| **Primary** | The single main action | Solid accent, high contrast |
| **Secondary** | Supporting alternative | Outlined or tinted |
| **Tertiary / ghost** | Low-emphasis, repeated actions | Text only |
| **Destructive** | Irreversible/damaging | Solid or outlined in error colour, never the default focus |
| **Link** | Navigation within text | Underlined text |

If a screen appears to need two primary buttons, the screen has two jobs — split it or demote one.

## Rules

1. **Label the outcome, not the mechanism.** "Send ₹1,250.00", "Add beneficiary", "Download statement" — never "Submit", "OK", "Continue" on a money action.
2. **Include the amount on money actions.** It is the last chance for the user to notice an error.
3. **Every button has all states**: default, hover, active/press, focus-visible, disabled, loading.
4. **Loading state replaces the label with a spinner *and keeps the width*** so the layout does not jump; the button is disabled while loading.
5. **Disable on submit immediately** to prevent double-tap — and back it with server-side idempotency. -> `../../fintech-engineer/references/idempotency.md`
6. **Never disable a submit button to enforce validation** without telling the user what is missing. A dead button with no explanation is a dead end. -> `forms.md`
7. **Destructive actions are never the default focus** and never adjacent to the safe action without separation. -> `destructive-actions.md`
8. **Minimum touch target 44×44 / 48×48**, achieved with padding. -> `accessibility.md`
9. **Icon-only buttons need an accessible label** and, in most financial contexts, a visible text label too.
10. **Button order is platform-consistent**: iOS/mobile — primary last (right) in a row, or stacked with primary on top; Android/Material — confirming action on the right. Follow the platform, and be consistent within the product.
11. **Full-width primary on mobile forms**, fixed above the keyboard where appropriate. -> `mobile.md`

## Loading and result feedback
```tsx
<Button state={state} onPress={submit}>
  {state === 'loading' ? <Spinner /> : `Send ${formatMoney(amount, currency)}`}
</Button>
// state: 'idle' | 'loading' | 'disabled'
```
Never show a success checkmark inside the button for a transaction that is still processing — that is a status claim, and it belongs to the result screen. -> `transaction-ui.md`

## Placement
- Mobile forms: sticky at the bottom, above the safe area and above the keyboard.
- Desktop forms: below the form, left-aligned with the fields (or right-aligned in a dialog footer — pick one and keep it).
- Page-level actions: top-right of the page header.
- Table row actions: trailing column or an overflow menu, not both.

## Common mistakes
- "Submit" on a payment button.
- Two solid accent buttons side by side.
- Button width changing when the label becomes a spinner.
- Disabled button with no explanation of what is missing.
- Double-tap creating two payments because only the visual was disabled.
- Destructive action styled identically to the primary action.
- Icon-only delete button with no label.
- Focus ring removed for aesthetics.
- Full-width buttons on desktop, stretching to 1200px.
- A "Cancel" button on a processing screen that does not actually cancel anything.

## Review checklist
- [ ] One primary action per screen
- [ ] Labels state the outcome; money actions include the amount
- [ ] All states implemented, including focus-visible and loading
- [ ] Width stable during loading; disabled while submitting
- [ ] Double-submit prevented in UI and server-side
- [ ] Destructive styling distinct and not default-focused
- [ ] Touch targets meet platform minimums
- [ ] Icon-only buttons labelled for assistive technology
- [ ] Placement and order consistent with the platform and across the product
