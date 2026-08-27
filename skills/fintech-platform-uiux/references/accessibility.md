# Accessibility

## Purpose
Make the product usable by everyone — including users with low vision, colour blindness, motor impairment, cognitive load, or a screen reader. In financial software this is both a legal exposure and a correctness issue: an unreadable amount is a wrong amount.

## Rules

### Contrast
- Body text ≥ **4.5:1**; large text (≥24px, or ≥19px bold) ≥ **3:1**.
- Meaningful UI boundaries and icons ≥ **3:1** (input borders, focus rings, chart lines).
- Verify with a tool in **both themes**. Muted grey on white frequently fails.
- Disabled elements may fall below, but must not be the only way information is conveyed.

### Colour independence
- Never convey status, direction or validity by colour alone. Pair with text and/or an icon.
- Test in greyscale — a screenshot converted to greyscale must still be fully readable.
- Positive/negative amounts carry a sign, not just a colour.

### Touch and pointer targets
- **44×44px (iOS) / 48×48dp (Android)** minimum, with at least 8px between adjacent targets.
- Achieve it with padding; the visible icon can be smaller.
- Never place a destructive action adjacent to a common one without separation.

### Keyboard (web)
- Everything operable without a mouse; logical tab order matching visual order.
- **Visible focus indicator** on every interactive element — never `outline: none` without a replacement.
- `Esc` closes modals; focus is trapped inside a modal and returns to the trigger on close.
- Skip-to-content link on data-heavy pages.
- Custom controls (dropdowns, date pickers, amount steppers) implement full keyboard semantics or use native elements.

### Screen readers
- Every input has a programmatically associated `<label>` — placeholder is not a label.
- Buttons have accessible names: "Send ₹1,250.00 to Priya", not "Submit".
- Amounts announce meaningfully: `aria-label="minus 1,250 rupees"` for `−₹1,250.00`.
- Status badges announce the status text, not just a colour swatch.
- Live regions for async outcomes: `aria-live="polite"` for status changes, `assertive` for errors.
- Tables use real `<table>` semantics with `<th scope>`; do not fake tables with divs.
- Icon-only buttons always have an accessible label.
- Decorative images/icons are `aria-hidden`.

### Forms
- Errors announced and associated: `aria-invalid`, `aria-describedby` pointing at the message.
- Error text is in text, not conveyed by a red border alone.
- Required fields marked in text, not only with an asterisk colour.
- Autocomplete attributes on name, email, phone, address, and one-time codes (`autocomplete="one-time-code"`).
- Grouped inputs (OTP digits) presented as a single labelled group.

### Motion
- Respect `prefers-reduced-motion` / OS reduce-motion: disable parallax, autoplay, large transitions.
- No content that flashes more than three times per second.
- Never rely on animation to communicate a state change — the state must be readable when still.

### Cognitive
- Plain language; no internal jargon or provider codes.
- One decision per screen in high-stakes flows.
- Session timeout warnings with an option to extend, and never data loss on expiry mid-form.
- Sufficient time for OTP entry, with a clear resend path.

## Testing
```
Automated:  axe / Lighthouse / eslint-plugin-jsx-a11y  (catches ~30% of issues)
Manual:     keyboard-only pass on every flow
            screen reader pass (VoiceOver / TalkBack / NVDA) on money flows
            greyscale screenshot review
            200% zoom / largest OS font
            contrast checked in light and dark
```
Automated tools do not find a wrong tab order, a meaningless button name, or a status conveyed by colour. Say what you tested and how.

## Common mistakes
- `outline: none` on focus for aesthetics.
- Placeholder used as the only label — it disappears on input.
- Icon-only "delete beneficiary" button with no accessible name.
- Status shown as a coloured dot only.
- `<div onClick>` instead of `<button>`, unreachable by keyboard.
- Error announced visually but never to assistive technology.
- Modal that does not trap focus, letting the user tab into the page behind.
- Fixed-height rows clipping text at large font sizes.
- Toast that disappears in 2 seconds carrying the only confirmation of a payment.
- Amount announced as "minus one two five zero point zero zero".

## Review checklist
- [ ] Contrast verified in both themes, all text and meaningful boundaries
- [ ] No information conveyed by colour alone; greyscale test passes
- [ ] Touch targets meet platform minimums with spacing
- [ ] Full keyboard operability with visible focus and correct order
- [ ] Modals trap and restore focus; Esc closes
- [ ] All inputs labelled; errors associated and announced
- [ ] Async status changes announced via live regions
- [ ] Icon-only controls have accessible names
- [ ] Reduced motion respected
- [ ] Tested at 200% zoom / largest OS font
