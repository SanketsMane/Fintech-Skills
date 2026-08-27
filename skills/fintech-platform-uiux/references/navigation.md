# Navigation

## Purpose
Let users find money, actions and history without thinking, and never lose their place mid-transaction.

## Principles
- Navigation depth costs trust. If a user cannot find their transaction history, they assume something is wrong.
- A money flow is a stack, not a tab. Once started, it owns the screen until it completes or is deliberately abandoned.
- Back must always be safe and predictable.

## Rules

1. **Primary destinations: 3–5.** Mobile bottom tabs; desktop persistent sidebar or top nav. More than five means the information architecture is wrong.
2. **Typical fintech IA**: Home/Wallet · Transactions · Send/Pay (or a central action) · Cards/Accounts · Profile. Admin products: Dashboard · Transactions · Settlements · Merchants/Users · Reports · Settings.
3. **Money flows are modal stacks**, not tabs. Entering "Send money" leaves the tab context; tabs do not remain tappable mid-flow on the confirmation step.
4. **Back never loses entered data silently.** Preserve form state; if leaving discards a draft, confirm first. -> `error-prevention.md`
5. **Back on a completed transaction returns to the list, not to the confirmation screen.** Reaching a "Confirm payment" screen again via back is a duplicate-payment risk — replace the history entry.
6. **Deep links must land authenticated and authorized**, and resolve to a valid state — a link to another user's transaction shows not-found, never a shell with data. -> `../../fintech-engineer/references/authorization.md`
7. **Breadcrumbs on desktop for anything more than two levels deep**, especially in admin consoles.
8. **The current location is always visible** — highlighted tab, highlighted sidebar item, page title.
9. **Never trap the user.** Every screen has a way out that does not require completing a transaction.
10. **Preserve list context on return**: scroll position, filters and page when coming back from a detail view.

## Patterns

**Mobile tab bar**
- 3–5 items, icon + label (never icon-only for financial destinations).
- A central prominent action (Pay/Scan) is acceptable and common; make it visually distinct.
- Hide the tab bar during a money flow's confirmation and result steps.
- Badge counts only for genuinely actionable items (pending approvals, failed payouts) — never vanity counts.

**Desktop sidebar**
- Grouped by domain: Money (transactions, settlements, payouts) · Customers · Reports · Settings.
- Collapsible, with the state remembered.
- Never more than two levels of nesting.

**Flow navigation (multi-step)**
- Show progress: "Step 2 of 3" or a stepper.
- Allow going back to change an earlier step without losing later input where possible.
- The final step is a review, and the action there is explicit ("Send ₹1,250.00"). -> `confirmation.md`

## URL and routing (web)
- Stable, human-readable, shareable: `/transactions/txn_01H8...`, `/settlements/2026-03`.
- Filters in query params so a filtered view can be shared or bookmarked.
- Never expose sequential internal ids.
- Handle the unauthorized/not-found case at the route level with a proper state, not a blank screen.

## Common mistakes
- Seven bottom tabs, or icon-only tabs the user must guess at.
- Transaction history buried under Profile → Account → History.
- Back from a success screen returning to the confirmation screen with the button still armed.
- Deep link opening a shell that then redirects to login and forgets the destination.
- Filters reset every time the user returns from a detail page.
- Modal opening a modal opening a drawer.
- Tab bar visible and tappable during payment confirmation, allowing a half-finished transfer to be abandoned invisibly.
- No indication of which section the user is in.

## Review checklist
- [ ] 3–5 primary destinations with labels
- [ ] Transaction history reachable in one tap/click
- [ ] Money flows run as a stack, isolated from tab switching
- [ ] Back is safe: no data loss, no re-armed confirm screens
- [ ] Deep links authenticated, authorized and state-valid
- [ ] Current location always indicated
- [ ] List context (scroll, filters) preserved on return
- [ ] No navigation dead ends
