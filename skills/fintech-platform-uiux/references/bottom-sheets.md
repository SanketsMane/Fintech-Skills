# Bottom Sheets

## Purpose
The default mobile pattern for secondary content, selection and confirmation — reachable with a thumb, dismissible with a gesture, and native-feeling on both platforms.

## When to use
- Selecting from a list (payment method, beneficiary, currency, filter values).
- Confirming an action with context.
- Showing detail without leaving the current screen.
- A short form (add a note, enter an amount).
- Contextual actions on a list item (long-press menu).

## When not to use
- Long or multi-step forms — use a full screen with proper navigation.
- Critical blocking confirmations where an accidental swipe-down would be harmful — use a non-dismissible dialog.
- Anything that must survive a back-navigation or be deep-linked.

## Rules

1. **Height fits the content**, up to ~90% of the screen. Do not open a full-height sheet for four options.
2. **Drag handle at the top** — it signals dismissibility and is the expected affordance on both platforms.
3. **Swipe down to dismiss**, plus a tap on the scrim, plus a visible close control for accessibility.
4. **Non-dismissible during a money operation.** While a payment is processing, lock the sheet and remove the handle.
5. **Detents where useful**: a half-height peek for a summary, expanding to full for detail.
6. **Scroll inside the sheet**, not the page behind it; lock background scroll.
7. **Respect the safe area** at the bottom — the primary action must sit above the home indicator, not under it. -> `mobile.md`
8. **Keyboard-aware**: when a field inside the sheet is focused, the sheet must move above the keyboard, not be covered by it.
9. **Focus management and announcement** for screen readers, as with a modal. -> `accessibility.md`
10. **One sheet at a time.** Replace rather than stack.

## Anatomy
```
                    ╭─────────────────╮
                    │       ───       │  drag handle
                    │  Select account │  title
                    ├─────────────────┤
                    │ ● HDFC ••••4321 │
                    │   ICICI ••••8890│
                    │   + Add account │
                    ├─────────────────┤
                    │   [  Continue ] │  action above the safe area
                    ╰─────────────────╯
```

## Platform notes
- **iOS**: `UISheetPresentationController` detents; grabber visible; corner radius follows the system.
- **Android**: `BottomSheetDialogFragment` / Material 3 bottom sheet; respect back-gesture dismissal and predictive back.
- **React Native**: `@gorhom/bottom-sheet` or the platform-native modal; verify keyboard avoidance and safe-area handling on both platforms — this is where most implementations break.

## Common mistakes
- Full-height sheet for a three-item list.
- No drag handle, so users do not realize it is dismissible.
- Sheet dismissible while a payment is processing.
- Keyboard covering the input inside the sheet.
- Primary action under the home indicator.
- Sheet opening another sheet.
- Background scrolling behind the sheet.
- Web modal reused verbatim on mobile as a centred dialog.
- Losing the user's selection when the sheet is dismissed accidentally, with no way to recover it.

## Review checklist
- [ ] Height matches content; detents used where helpful
- [ ] Drag handle, swipe-dismiss, scrim tap and an accessible close control
- [ ] Locked and handle-free during money operations
- [ ] Background scroll locked; content scrolls inside
- [ ] Safe-area and keyboard handling verified on both platforms
- [ ] Focus management and screen-reader announcement
- [ ] No stacked sheets
