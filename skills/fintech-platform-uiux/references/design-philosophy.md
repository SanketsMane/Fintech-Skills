# Design Philosophy

## Purpose
The standards that make a financial interface feel trustworthy, and the decisions to make when nobody gives you a spec.

## What a fintech UI is for
The user opens a financial app to answer a question or complete a transaction under some anxiety. Every design decision either reduces that anxiety or adds to it.

Three questions must always be answerable in under two seconds:
1. **How much do I have / how much is this?**
2. **What state is my money in?**
3. **What happens if I press this?**

## Principles

1. **Clarity over beauty.** A screen that is plain and unambiguous beats one that is elegant and misreadable.
2. **Trust is built with consistency**, not with decoration. The same status looks the same everywhere, always.
3. **Numbers are the interface.** Type, alignment and hierarchy exist to serve the numbers, not to decorate around them.
4. **Never imply more certainty than exists.** Pending is not success. Estimated is not final.
5. **Density is respectful.** Financial users scan lists; making them scroll through oversized cards wastes their time.
6. **Show the whole cost before the commitment**, never after.
7. **Reversibility drives friction.** Irreversible actions get a review step; reversible ones get out of the way.
8. **Quiet by default, loud when it matters.** If everything is highlighted, nothing is.
9. **Errors are part of the product.** Design them as carefully as the success path — they occur more often and matter more.
10. **The user's money, the user's language.** No internal codes, no provider jargon, no "error 4032".

## Deciding without a designer
When the user has not given a spec, decide and state the decision in one line. Defaults that work:

| Decision | Default |
| --- | --- |
| Layout | Single column on mobile; content max-width ~1200px on desktop with a persistent nav |
| Primary colour | One accent, used for primary actions only — not for decoration |
| Surfaces | Flat with a 1px border; elevation only for genuinely floating layers |
| Radius | 8px for containers, 6px for controls; consistent everywhere |
| Type | System font stack; tabular numerals for all money |
| Spacing | 4px base scale; 24px between sections, 12–16px inside a group |
| Density | Compact rows (48–56px) in transaction lists; comfortable in forms |
| Charts | One per screen, answering one question, with the number stated in text too |
| Motion | 150–250ms, ease-out, and nothing that delays a money action |

Match the project's existing system first. These defaults apply only where none exists.

## The trust vocabulary
- Exact amounts, never approximations, unless labelled "estimated" or "approx."
- Timestamps with timezone or clear relative time.
- Reference ids visible and copyable on every transaction.
- Masked sensitive data by default, revealed deliberately.
- Explicit account names, not "Account 1".
- Real balance labels: "Available", "On hold", "Pending", "Total".
- Fees itemized, never bundled silently into a total.

## What breaks trust instantly
- A number that changes on refresh with no explanation.
- A success screen for a transaction that is still processing.
- A balance that does not match the transaction list.
- An error that says nothing about whether money moved.
- Different status names for the same state on different screens.
- A confirm button that fires twice.
- Truncated or rounded amounts.
- Fine print that reveals a fee after the user commits.

## Common mistakes
- Designing the happy path and treating loading/empty/error as leftovers.
- Copying a consumer social-app aesthetic onto financial data.
- Using colour as the only status signal.
- Optimistic UI on money movement.
- Filling a dashboard with metrics because the space existed.
- Making the destructive action the visually dominant one.
- Assuming desktop layout logic works on a 360px screen.

## Review checklist
- [ ] The three questions are answerable in two seconds
- [ ] One primary action per screen, visually obvious
- [ ] Status language and treatment consistent with the rest of the product
- [ ] All four+ states designed
- [ ] Full cost visible before commitment
- [ ] Nothing implies more certainty than the system has
- [ ] Decisions taken are stated, not silently assumed
