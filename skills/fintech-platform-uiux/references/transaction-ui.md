# Transaction UI

## Purpose
Show transaction lists and details so state is never misread and every question a user has is answered on the screen.

## The cardinal rule
**A transaction never looks successful until it is successful.** Pending, processing and successful get distinct visual treatments. A green tick on a processing payout is a defect that generates support load and duplicate payments.

## Status system — fixed across the product

| Status | Colour | Icon | Label | User meaning |
| --- | --- | --- | --- | --- |
| Pending | amber | clock | Pending | Not started/awaiting something |
| Processing | blue | spinner/arrows | Processing | In progress with the bank/provider |
| Succeeded | green | check | Completed | Done, money moved |
| Failed | red | alert | Failed | Did not happen; money not taken (say so) |
| Reversed | grey | undo | Reversed | Undone |
| Refunded | blue | return | Refunded | Money returned |
| Disputed | amber | flag | Disputed | Under investigation |
| Expired | grey | clock-off | Expired | Timed out; not completed |
| On hold | amber | lock | On hold | Held for review |

Never invent per-screen variants. Never show a raw backend status (`PROCESSING_2`, `psp_captured`).

## List row anatomy

```
┌───────────────────────────────────────────────────────────┐
│ [icon]  Priya Sharma                        −₹1,250.00    │
│         UPI · Today 09:21                   ● Completed   │
└───────────────────────────────────────────────────────────┘
```
- **Left**: counterparty or description (primary), method + timestamp (secondary).
- **Right**: amount with direction (primary), status badge (secondary).
- Amount right-aligned, tabular, never truncated.
- Row height 56–72px on mobile; entire row tappable.
- Group by day with sticky date headers on long lists.
- Pending/processing rows: subtle tinted background or left border, plus the badge — a difference visible at a glance while scrolling.

## Detail view — must answer everything

```
      −₹1,250.00
      ● Processing
      To Priya Sharma · UPI

  Status timeline
    ✓ Initiated        14 Mar, 09:21:04
    ● Processing       14 Mar, 09:21:07 — with the bank
    ○ Completed        expected by 13:00

  Details
    From              Wallet (Available)
    Amount            ₹1,250.00
    Fee               ₹0.00
    Total debited     ₹1,250.00
    Reference         TXN-8842-K            [copy]
    UPI ref           4023...871            [copy]
    Note              Dinner

  [ Share receipt ]   [ Report an issue ]
```

Requirements:
- Amount and status at the top, largest elements.
- A **status timeline** for anything asynchronous, with timestamps and the expected next step.
- Full breakdown: amount, fee, tax, net/total — matching what was shown before confirmation.
- References visible and copyable.
- Actions appropriate to the state: cancel only while genuinely cancellable; dispute/report always; receipt only for terminal success.
- Failure shows the reason in plain language and whether money was taken.

## Failure copy
```
Failed — no money was deducted
Your bank declined this transfer. This usually happens when the daily limit is
reached or the account details are incorrect.
Reference TXN-8842-K
[ Try again ]  [ Contact support ]
```
Say whether money moved. Say what to do. Never show a provider error code as the message. -> `error-states.md`

## Filtering and search
- Default range: last 30 days, clearly stated.
- Filters: date range, status, type, direction, amount range, counterparty.
- Active filters shown as removable chips with a clear-all.
- Result count and the applied range always visible.
- Empty results distinguish "no transactions yet" from "no results for these filters". -> `empty-states.md`
-> `filters.md`, `search.md`

## Performance
- Virtualize long lists; do not render 5,000 rows.
- Cursor pagination or infinite scroll with a stable ordering — offset pagination duplicates and skips rows as new transactions arrive.
- Skeleton rows matching the real row height so nothing shifts. -> `skeletons.md`

## Common mistakes
- Green tick on a processing transaction.
- Status shown as a coloured dot with no label.
- Raw backend status strings in the UI.
- Amount truncated or abbreviated in a narrow column.
- No fee breakdown in the detail, so the debited total does not match the amount shown.
- No reference id, making support impossible.
- "Cancel" available on a transaction that cannot be cancelled — it fails and destroys trust.
- Infinite scroll that reshuffles as new transactions arrive.
- Failure message that does not say whether money was taken.
- Pending and completed rows visually identical.

## Review checklist
- [ ] Fixed status vocabulary with colour + icon + label
- [ ] Pending/processing visually distinct from success in list and detail
- [ ] Amounts right-aligned, tabular, signed, never truncated
- [ ] Detail includes timeline, full breakdown and copyable references
- [ ] Failure states say whether money moved and what to do
- [ ] Actions match the actual state
- [ ] Filters, counts and date range visible; empty vs no-results distinguished
- [ ] Long lists virtualized; stable pagination; skeletons match row height
