# Modals and Dialogs

## Purpose
Interrupt the user only when the decision genuinely cannot wait or belongs to a separate context.

## When a modal is right
- Confirming a destructive or irreversible action. -> `confirmation.md`
- A short, focused task that must complete or be abandoned (step-up authentication, quick edit).
- Critical information the user must acknowledge before continuing.

## When a modal is wrong
- Long forms — use a page or a full-screen flow.
- Content the user needs to reference against the page behind it.
- On mobile, where a bottom sheet is almost always better. -> `bottom-sheets.md`
- Marketing, upsells, or "rate our app" — never on a financial screen, never mid-transaction.
- Multi-step wizards — use a dedicated route so back and refresh work.

## Rules

1. **One modal at a time.** Never open a modal from a modal.
2. **Focus is trapped inside** while open, and returns to the trigger element on close. -> `accessibility.md`
3. **`Esc` closes**, and clicking the overlay closes — **except** when data would be lost or a transaction is in progress; then confirm or block, and say why.
4. **Never dismissible during a money operation.** While a payment is processing, the modal cannot be closed and the action cannot be repeated.
5. **Title states the decision**; body gives the consequence; buttons state the outcomes.
6. **Maximum width ~480–560px** for dialogs; scroll the body, not the whole modal, when content is long, keeping the header and footer visible.
7. **`aria-modal="true"`, `role="dialog"`, labelled by the title.** Background content is `inert`/`aria-hidden`.
8. **Prevent background scroll** without causing the page to jump.
9. **On mobile, render as a bottom sheet** unless the content is a true blocking confirmation.
10. **Never put a payment form in a modal** where a redirect or app switch will occur — the return context is fragile.

## Anatomy
```
┌──────────────────────────────────────────┐
│  Delete this beneficiary?            ✕   │
├──────────────────────────────────────────┤
│  Priya Sharma · HDFC ••••4321            │
│  You'll need to add and verify this       │
│  account again to send money to it.       │
│  Past transfers are not affected.          │
├──────────────────────────────────────────┤
│              [ Cancel ]  [ Delete ]       │
└──────────────────────────────────────────┘
```
- Title = the question or the action.
- Body = the concrete consequence, including what is *not* affected.
- Buttons = named outcomes; destructive one clearly styled and not default-focused.

## Loading inside a modal
When the modal action triggers an async operation:
- Disable both buttons; show the spinner in the action button.
- Do not allow dismissal.
- On completion, either close and show a toast, or transform the modal content to the result — pick one convention and keep it.

## Common mistakes
- Modal on modal, with focus and Esc handling breaking.
- Closing on overlay click and discarding a half-filled form.
- Dismissible modal during payment processing, so the user closes it and retries.
- "Are you sure?" with Yes/No buttons and no statement of consequence.
- Full-screen modal on desktop for a two-line confirmation.
- Desktop modal rendered at 480px wide on a 360px phone.
- Background page scrolling behind an open modal.
- Focus starting on the destructive button.
- Modal used for a five-step KYC flow, breaking back navigation.

## Review checklist
- [ ] Modal justified; not a substitute for a page or a sheet
- [ ] Focus trapped and restored; Esc and overlay behaviour deliberate
- [ ] Non-dismissible during money operations
- [ ] Title states the decision; body states the consequence; buttons name outcomes
- [ ] Destructive action distinct and not default-focused
- [ ] Correct ARIA roles and labelling; background inert
- [ ] Body scrolls with header/footer fixed for long content
- [ ] Mobile renders as a bottom sheet where appropriate
