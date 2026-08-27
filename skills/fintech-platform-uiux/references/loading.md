# Loading States

## Purpose
Keep the user informed and calm while the system works — and never let a loading state imply an outcome that has not happened.

## The financial rule
**Never optimistically render money as moved.** Optimistic UI is appropriate for a like, a draft or a reorder. It is not appropriate for a debit, a credit, a transfer or a payout. Show the real state; wait for the server.

## Choosing the right indicator

| Duration / context | Indicator |
| --- | --- |
| < 300ms | Nothing — showing a spinner causes a flash |
| 300ms – 1s | Inline spinner in the affected component |
| 1s – 3s | Skeleton matching the final layout. -> `skeletons.md` |
| > 3s, known steps | Progress with a description of the step |
| > 3s, unknown | Message explaining what is happening and expected duration |
| Money operation | Dedicated processing state, blocking, with a reference id |
| Background task | Non-blocking banner or notification when done |

## Rules

1. **Never block the entire screen for a partial load.** Render what is available; load the rest in place.
2. **Preserve layout.** Skeletons and placeholders occupy the final dimensions so nothing shifts when data arrives.
3. **Disable the action, do not hide it.** A button that disappears while loading makes the user think their tap failed.
4. **Money operations get a real processing screen**, with the amount, the recipient, a reference id, an expected duration and an explicit "do not retry / do not close".
5. **Set a timeout and design the timeout state.** An infinite spinner is the worst possible outcome — after N seconds, show what to do and how to check the status.
6. **Stale data must be labelled** ("as of 09:21") rather than silently shown as current. -> `offline.md`
7. **Cancel where genuinely cancellable.** Never show a cancel that does nothing, and never on an in-flight money movement that cannot be recalled.
8. **Announce loading and completion** to assistive technology via live regions.
9. **Avoid spinner storms**: one coordinated loading state per region, not one per element.
10. **Minimum display time (~400ms)** for a shown spinner, to avoid a jarring flash when the response is fast.

## Processing state for money
```
        ⟳
   Processing your transfer
   ₹1,250.00 to Priya Sharma

   This usually takes a few seconds but can take
   up to 2 minutes. Please don't close this screen.

   Reference TXN-8842-K
```
If it exceeds the expected time:
```
   Still processing
   This is taking longer than usual. Your money is safe and the
   transfer is still in progress. We'll notify you when it completes.
   You can safely leave this screen — do not try again.
   Reference TXN-8842-K
   [ Track status ]   [ Done ]
```
This screen prevents duplicate submissions, which is its most valuable function.

## Progressive loading pattern
```
1. Render the shell immediately (header, nav, section titles)
2. Balance loads first — it is what the user came for
3. Actions become enabled as their prerequisites load
4. Transaction list streams in with skeleton rows
5. Charts and analytics load last
```
Prioritize by what the user needs, not by what is fastest to fetch.

## Common mistakes
- A full-page spinner for a dashboard where the balance was already available.
- Optimistically adding a transaction to the list before the server confirms.
- Infinite spinner with no timeout and no escape.
- Layout jumping as each section loads.
- Button hidden during submit, so the user taps where it was and hits something else.
- "Cancel" on a processing payment that does nothing.
- Skeletons that look nothing like the final content, causing a visible re-layout.
- Loading state not announced, leaving screen-reader users with silence.
- Spinner flashing for 80ms on a fast response.

## Review checklist
- [ ] No optimistic rendering of money movement
- [ ] Indicator matches expected duration; no flash on fast responses
- [ ] Layout preserved; skeletons match final dimensions
- [ ] Actions disabled, not hidden
- [ ] Money operations show a blocking processing state with reference and guidance
- [ ] Timeout state designed with a clear next step
- [ ] Stale data labelled
- [ ] Cancel offered only where real
- [ ] Loading and completion announced to assistive technology
