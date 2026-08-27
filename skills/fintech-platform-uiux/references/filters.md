# Filters

## Purpose
Let users narrow large financial data sets quickly, and always know exactly what they are looking at.

## Rules

1. **The active filter state is always visible** as chips or a summary line. A user must never wonder why a total looks wrong because of a forgotten filter.
2. **Default range stated explicitly**: "Last 30 days" shown, not implied.
3. **One-tap clear all**, plus individual chip removal.
4. **Result count and the applied range shown together**: "247 transactions · 1–31 Mar 2026".
5. **Filters are shareable and restorable** — encoded in the URL on web, restored on back navigation.
6. **Common presets first**: Today, Last 7 days, This month, Last month, Custom.
7. **Apply is explicit on mobile** (bottom sheet with an Apply button showing the resulting count where cheap to compute); live-apply is acceptable on desktop for cheap filters.
8. **Filters that produce zero results explain why** and offer to relax the narrowest one. -> `empty-states.md`
9. **Never silently drop an invalid filter.** If a date range is invalid, say so.
10. **Filtered totals must state that they are filtered.**

## Financial filter set
Date range (with presets) · Status · Type/direction · Amount range · Currency · Payment method · Counterparty/merchant · Reference id · Settlement/batch id · Tags.

For admin consoles add: user/merchant, provider, failure reason, risk flag, reconciliation state.

## Layout by platform
- **Desktop**: an inline filter bar above the table, with an "More filters" popover for the long tail.
- **Tablet**: a collapsible drawer.
- **Mobile**: a bottom sheet with grouped sections and a sticky Apply button. -> `bottom-sheets.md`

```
[ Last 30 days ▾ ] [ Status: Completed ✕ ] [ Amount: ₹1,000–₹10,000 ✕ ]  [ Clear all ]
247 transactions · 1–30 Mar 2026 · Total out ₹1,24,500.00
```

## Date range specifics
- Show the resolved absolute dates for any preset ("Last 7 days · 8–14 Mar").
- Include the timezone where cutoffs matter (settlements, statements).
- Prevent invalid ranges (end before start) at input, not on submit.
- Cap the maximum range if the backend requires it, and say what the cap is rather than failing.

## Saved views
For admin and merchant consoles, saved filter sets are high value: "Failed payouts this week", "Unreconciled over ₹10,000". Let users name, save, share and set a default.

## Common mistakes
- Filters applied but not displayed, so the totals look wrong and users report a bug.
- Filters reset when returning from a detail view.
- A date picker that allows a 5-year range which then times out.
- Filter state not in the URL, so a filtered view cannot be shared with support.
- "No results" with no indication of which filter is responsible.
- Applying filters live on mobile, causing a request per tap.
- Currency filter missing in a multi-currency product, producing meaningless totals.
- Amount range inputs accepting free text without validation.

## Review checklist
- [ ] Active filters always visible and individually removable
- [ ] Default range explicit; presets provided
- [ ] Result count and resolved date range shown together
- [ ] State encoded in the URL and preserved on back navigation
- [ ] Mobile uses an explicit Apply action
- [ ] Zero-result state explains and offers a fix
- [ ] Invalid or capped ranges handled with clear messaging
- [ ] Filtered totals labelled as filtered
