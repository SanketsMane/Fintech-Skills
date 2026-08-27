# Impact Analysis

## Purpose
Determine the full blast radius of a change **before** implementing it. Mandatory for HIGH and CRITICAL changes. This is the single highest-value step in fintech engineering.

## When it is mandatory
Schema changes; balance, wallet or ledger logic; transaction logic; payment, payout, refund or reversal flows; authentication or authorization; API contracts; any financial calculation (fees, commission, cashback, tax, FX); webhook processing; settlement or reconciliation logic; anything a scheduled job depends on.

## The twelve questions
Answer all of them in writing. "I don't know" is a valid answer that becomes a task.

1. **What calls this code?** Every caller: routes, services, jobs, consumers, admin tools, scripts, tests.
2. **What does this code call?** Downstream services, providers, DB, cache, queue.
3. **What data does it write?** Tables, columns, and whether any of them is financial.
4. **What reads that data afterwards?** Reports, statements, reconciliation, exports, analytics, other services.
5. **Which API contracts change?** Fields added/removed/renamed/re-typed; status codes; error shapes.
6. **Which screens are affected?** Web, mobile, admin. Mobile matters most — old app versions stay in the wild.
7. **Which background jobs are affected?** Anything reading these rows or depending on this status value.
8. **What existing tests cover this?** Which will fail, which should have failed and did not.
9. **What happens on failure at each step?** Build the failure matrix (below).
10. **What happens if this executes twice?** Concretely — which rows are written twice, which money moves twice.
11. **What happens if two of these run concurrently on the same entity?** Interleave the steps and find the bad ordering.
12. **What is the rollback story?** Can the code revert? Can the migration revert? What about rows written by the new version?

## Failure matrix
For every step that crosses a boundary (DB, provider, queue, another service):

| Scenario | What happens now | What should happen | Detection | Recovery |
| --- | --- | --- | --- | --- |
| Provider times out (outcome unknown) | | | | |
| Provider returns error after charging | | | | |
| Provider succeeds, our DB write fails | | | | |
| Our DB commits, provider call fails | | | | |
| Request retried by client | | | | |
| Two identical requests in parallel | | | | |
| Consumer receives the event twice | | | | |
| Process crashes mid-flow | | | | |
| Partial success in a batch | | | | |
| Webhook arrives before our record exists | | | | |
| Webhook arrives out of order | | | | |

Any row whose "what happens now" is unknown is a blocker, not a note.

## Rules
- Do the analysis **before** implementation, not as documentation afterwards.
- "Small change" is not a reason to skip it — one-line changes to money logic are the classic incident source.
- Search the whole repository for callers; do not rely on IDE intuition or on the first grep hit.
- Include non-code consumers: BI dashboards, exports, partner integrations, mobile clients you cannot update.
- If a field's meaning changes, treat it as a breaking change even if the type does not.

## Implementation guidance

```bash
# callers of a symbol
grep -rn "creditWallet\|credit_wallet" --include=*.{ts,js,java,py,go} . | grep -v test
# readers of a column
grep -rn "available_balance" . | head -50
# consumers of an event/status
grep -rn "PAYOUT_PROCESSING\|payout.processing" . | head -50
# tests touching this area
grep -rln "wallet\|balance" $(git ls-files '*test*' 2>/dev/null) 2>/dev/null | head -30
```

Then write the summary in the template: `../templates/impact-analysis.md`.

## Worked example — "add a 1% withdrawal fee"

Looks trivial. Actual impact:
- Withdrawal service (deduct fee), fee ledger account (new postings), balance check (must now cover amount + fee)
- Minimum withdrawal validation (fee may exceed small amounts), maximum (fee on top of limit?)
- Payout provider request amount vs debited amount now differ — reconciliation matcher must know
- Statements, exports and the merchant dashboard must show the fee line
- Refund/reversal of a withdrawal: is the fee returned? Business decision — **ask**
- Mobile app shows "you will receive X" — old versions will show the wrong number
- Existing tests assert exact balances and will fail; failing tests here are the system working
- Historical rows have no fee — reports must not retroactively apply it
- Rounding: 1% of 33 minor units — who gets the fraction? Must be defined once

Risk class: CRITICAL. This is why the analysis is not optional.

## Common mistakes
- Analysing only the file being edited.
- Forgetting mobile clients and third-party API consumers.
- Ignoring the reporting and reconciliation side of a data change.
- Treating an enum addition as safe when consumers `switch` exhaustively or persist the string.
- Skipping the "executes twice" and "runs concurrently" questions because the current code is single-threaded today.

## Review checklist
- [ ] All twelve questions answered in writing
- [ ] Failure matrix complete with no unknown rows
- [ ] Callers and readers enumerated from an actual search
- [ ] API/contract compatibility assessed, including mobile
- [ ] Affected tests identified
- [ ] Reconciliation/reporting impact considered
- [ ] Rollback path defined for both code and data
- [ ] Business-rule questions raised with the user before coding
