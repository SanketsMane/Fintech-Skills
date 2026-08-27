# Empty States

## Purpose
Turn "there is nothing here" into a clear explanation and a next action. Empty states are the most-skipped and most-visible part of a new user's experience.

## The three kinds — never conflate them

| Kind | Cause | Message | Action |
| --- | --- | --- | --- |
| **First use** | The user has no data yet | Explain what will appear here | The first action |
| **No results** | Filters/search excluded everything | State the query and filters | Clear or widen filters |
| **Cleared** | The user completed or removed everything | Acknowledge | Optional next step |

Showing "No transactions found" when the user has simply filtered to last week is a bug that generates support contacts.

## Rules

1. **Say why it is empty**, specifically.
2. **Offer the next action** as a real button, not a suggestion in prose.
3. **Never blame the user.** "No results for 'TXN-88'" not "You searched incorrectly".
4. **Keep the surrounding UI** — filters, search, tabs and the page header stay visible so the user can change the query.
5. **Restrained illustration.** A small icon is enough; a large decorative graphic in a financial product looks unserious. Never an emoji.
6. **Distinguish empty from error.** A failed request is an error state, not an empty state. -> `error-states.md`
7. **Distinguish empty from loading.** Do not flash an empty state while data is in flight. -> `skeletons.md`
8. **Different empty states for different roles** — a new merchant's empty settlement list needs different guidance from an admin's.

## Examples

**First use**
```
        ⃞
   No transactions yet
   When you send or receive money, it'll appear here.
   [ Add money ]
```

**No results**
```
        ⌕
   No transactions match these filters
   1–7 Mar 2026 · Status: Failed · Amount over ₹10,000
   [ Clear filters ]   [ Search all time ]
```

**Cleared / all done**
```
        ✓
   No pending approvals
   Everything's up to date. New payout requests will appear here.
```

**Blocked / gated** (not truly empty — see `permission-states.md`)
```
        🔒
   Verify your identity to see settlements
   Settlement reports are available once your account is verified.
   [ Verify now ]
```

## Financial-specific empty states worth designing
- No transactions yet → prompt the first deposit
- No beneficiaries → add one, with the verification requirement stated
- No payment methods → add one
- Zero balance → add money, with the minimum stated
- No settlements yet → explain the settlement schedule and when the first will arrive
- No disputes → reassuring, with a link to how disputes work
- No KYC submitted → the verification prompt with the limits gained
- Statement period with no activity → "No activity between 1–31 Mar" plus the option to change the period

## Common mistakes
- One generic "No data" for every case.
- Empty state that hides the filters, so the user cannot see or change what caused it.
- A large illustration and no action.
- Empty state shown while loading.
- Empty state shown on a request failure, hiding a real error and a retry.
- "No results" without echoing the search term or the filters.
- Emoji or playful copy on a financial screen.
- New merchant seeing an empty settlements table with no explanation of the schedule.

## Review checklist
- [ ] First-use, no-results and cleared states distinguished
- [ ] Reason stated specifically, including the active query/filters
- [ ] A real next action offered
- [ ] Surrounding controls remain visible
- [ ] Not confused with loading or error states
- [ ] Restrained visuals; professional copy
- [ ] Role-appropriate guidance
