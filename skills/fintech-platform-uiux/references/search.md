# Search

## Purpose
Let users find a specific transaction, beneficiary or record quickly — usually because something is wrong and they are anxious.

## Rules

1. **Search what users actually have**: a reference id, an amount, a name, a phone number, a UTR, a date. Support all of them in one field.
2. **Detect the query type** and search accordingly: a 12-digit numeric string is probably an account or reference; `name@bank` is a VPA; `₹1,250` or `1250` is an amount; a 10-digit number may be a phone.
3. **Debounce input** (250–350ms) and cancel superseded requests.
4. **Show what was searched and how many results**, with the query echoed.
5. **Highlight the matching part** of each result.
6. **Recent searches** are valuable in financial products — users look up the same beneficiary repeatedly.
7. **Empty query state**: show recent searches and suggestions, not a blank panel.
8. **No-results state** suggests what to try: check the reference format, widen the date range, clear filters. -> `empty-states.md`
9. **Search respects the active filters**, and says so — or offers "search all transactions instead".
10. **Never search on every keystroke against an expensive backend**; and never block the UI while searching.
11. **Server-side search over the full data set**, not client-side filtering of the loaded page — a user searching for a 6-month-old transaction must find it.
12. **Results are authorized** — search must never surface another user's or tenant's records. -> `../../fintech-engineer/references/authorization.md`

## Result presentation
```
  🔍 TXN-8842                                          ✕

  3 results in the last 30 days · Search all time →

  ├ Priya Sharma            −₹1,250.00   ● Completed
  │ TXN-8842-K · 14 Mar 09:21
  ├ Refund · Acme Store     +₹1,250.00   ● Completed
  │ TXN-8842-R · 14 Mar 11:04
  └ ...
```
Show enough per result to identify it without opening: counterparty, amount, status, reference, date.

## Amount search
Users often search by amount, and it is genuinely useful. Support:
- Exact: `1250` → matches ₹1,250.00
- Range: `1000-2000`
- Approximate: match to the nearest unit and show the closest results
Never require the currency symbol or the exact decimal form.

## Performance
- Index the fields users search (reference, counterparty, amount, date).
- Cap results and paginate; show the count.
- For large historic ranges, offer an async search with a notification rather than a timeout.
- Show a loading state in the results area, not a full-page spinner. -> `loading.md`

## Common mistakes
- Search that only matches the description field, so a reference id finds nothing.
- Client-side filtering of the loaded page, so older transactions are unfindable.
- No debounce, firing a request per keystroke.
- Case-sensitive or whitespace-sensitive reference matching.
- Results that ignore the fact that a filter is active, or silently apply one.
- No recent searches, forcing re-typing of long references.
- Search box that clears on navigation back from a result.
- Cross-tenant leakage in admin search.

## Review checklist
- [ ] Multiple query types recognized (reference, amount, name, phone, UTR)
- [ ] Server-side, full-history search with indexed fields
- [ ] Debounced with request cancellation
- [ ] Query, result count and active filters shown
- [ ] Matches highlighted; results identifiable without opening
- [ ] Recent searches and suggestions in the empty state
- [ ] No-results state offers concrete next steps
- [ ] Results authorization-scoped
