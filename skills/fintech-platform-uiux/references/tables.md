# Tables

## Purpose
Present transaction and settlement data so it can be scanned, sorted, compared and exported — on every screen size.

## Rules

1. **Amounts right-aligned, tabular numerals, consistent decimals.** This is what makes a column scannable.
2. **Text left-aligned; dates left-aligned; status left-aligned or as a badge column.**
3. **Column order follows reading priority**: identity/description first, amount and status last (right), metadata in between.
4. **Row height 44–56px.** Dense enough to scan, tall enough to tap.
5. **Sticky header** on scroll; sticky first column on horizontally scrolling tables.
6. **Zebra striping is optional; row borders are better.** Never both.
7. **Sortable columns show the current sort state** and sort server-side for large data sets.
8. **Never truncate amounts, ids or statuses.** Truncate descriptions and names, with the full value on hover/long-press.
9. **Row click opens the detail**; inline actions live in a trailing actions column or an overflow menu — never both an action and a row click competing for the same tap.
10. **Selection with bulk actions** must show the count and the total value of the selection when money is involved: "12 selected · ₹1,24,500.00".
11. **Pagination is cursor-based** for financial lists; show the range and total where feasible ("1–50 of 1,247").
12. **Export the full result set**, not the current page. Large exports run asynchronously with a notification when ready.
13. **Semantic table markup** (`<table>`, `<th scope>`) for accessibility — never a grid of divs. -> `accessibility.md`

## Mobile strategy (choose one explicitly)
- **Stacked rows** — default for transaction lists. Two lines: description/date left, amount/status right. -> `transaction-ui.md`
- **Priority columns** — show 3, reveal the rest in the detail view.
- **Horizontal scroll** — only for genuinely tabular admin data; freeze the first column and make the scroll affordance visible.

Never hide financial columns (fee, tax, net) without an accessible detail view.

## Anatomy
```
┌──────────────────────────────────────────────────────────────────────┐
│ Date ↓        Description        Reference     Status      Amount    │  sticky header
├──────────────────────────────────────────────────────────────────────┤
│ 14 Mar 09:21  Priya Sharma       TXN-8842-K   ● Completed  −₹1,250.00│
│ 14 Mar 08:02  Cashback           TXN-8841-B   ● Completed     +₹50.00│
│ 13 Mar 19:44  Bank transfer      TXN-8836-P   ● Processing −₹5,000.00│
├──────────────────────────────────────────────────────────────────────┤
│ Showing 1–50 of 1,247                              [Prev] [Next]     │
└──────────────────────────────────────────────────────────────────────┘
```

## States
- **Loading**: skeleton rows matching the real row height and column widths. -> `skeletons.md`
- **Empty (no data)**: explain and offer the first action.
- **Empty (no results)**: distinguish from no-data; show the active filters and a clear-filters action. -> `empty-states.md`
- **Error**: retain the table frame, show an inline error with retry — do not blank the page. -> `error-states.md`
- **Partial**: when some rows failed to load or some values are unavailable, mark those cells rather than showing zero.

## Totals and aggregates
- A totals row (or summary strip above the table) is valuable in financial tables: count, total in, total out, net.
- Totals must reflect the **filtered** set, and say so.
- Never show a total that mixes currencies.
- Distinguish pending from settled in any total.

## Common mistakes
- Amounts left-aligned or proportional-figure, making the column unreadable.
- Truncated reference ids with no copy affordance.
- Ten columns on desktop crammed into a horizontal scroll on mobile with no first-column freeze.
- Row click and inline buttons competing, so users accidentally trigger actions.
- Client-side sorting of a paginated set, which sorts only the visible page.
- Export limited to the current page.
- Offset pagination on a live transaction list, duplicating rows as new ones arrive.
- Totals that include a different set than the visible filter.
- Divs pretending to be a table, unusable with a screen reader.

## Review checklist
- [ ] Amounts right-aligned, tabular, full precision, never truncated
- [ ] Column priority sensible; sticky header
- [ ] Explicit mobile strategy; no financial data hidden without access
- [ ] Sorting and pagination server-side and cursor-based for large sets
- [ ] All states designed: loading, empty, no-results, error, partial
- [ ] Bulk selection shows count and total value
- [ ] Export covers the full result set
- [ ] Totals match the filtered set and never mix currencies
- [ ] Semantic table markup
