# Wallet UI

## Purpose
Present balances so the user always knows exactly how much they can spend right now, and why the rest is not spendable.

## The balance problem
Most wallet bugs users report are not bugs — they are a UI that showed one number when several exist. Solve it by naming every balance.

| Balance | Label | Meaning |
| --- | --- | --- |
| Available | **Available** | Spendable now — this is the hero |
| Held | **On hold** | Reserved for in-flight payouts/authorizations |
| Pending credit | **Pending** | Incoming, not yet usable |
| Total | **Total balance** | Available + on hold |

## Rules

1. **The hero number is Available**, labelled explicitly. Never show an unlabelled "Balance".
2. **Show the other balances if they are non-zero**, as secondary lines, each tappable to an explanation of what it is and when it clears.
3. **Never sum across currencies.** Multi-currency wallets get a currency selector or separate cards, never a combined total.
4. **Show the "as of" time** and a manual refresh. If the value can be stale, say so.
5. **Balance and transaction list must agree.** If the list shows a credit the balance does not reflect yet, label the credit as pending.
6. **Primary actions directly under the balance**: 3–4 maximum, labelled, icon + text.
7. **Balance visibility toggle** (eye icon) for public places — remember the preference per device.
8. **No decorative gradient card behind the balance.** Contrast on a gradient is unreliable and it reads as consumer-app decoration. A plain surface with strong typography looks more trustworthy.
9. **Low/zero balance is a state with a next action**, not just a zero. -> `empty-states.md`
10. **Frozen, restricted or limited accounts show the reason and the resolution path** prominently, not hidden in settings. -> `permission-states.md`

## Layout

```
┌──────────────────────────────────────────┐
│ Available balance                    👁   │
│ ₹12,450.00                                │
│ On hold ₹2,000.00 · Pending ₹500.00  →   │
│ Updated 2 min ago                    ↻    │
└──────────────────────────────────────────┘
   [ Add money ]  [ Send ]  [ Withdraw ]  [ History ]

  ! Complete KYC to raise your limit to ₹1,00,000  →

  Recent activity
  ├ Priya Sharma          Today 09:21    −₹1,250.00  Completed
  ├ Cashback              Yesterday      +₹50.00     Completed
  └ Bank transfer         12 Mar         −₹5,000.00  Processing
                                            View all →
```

## Balance explanation sheet
When the user taps "On hold" or "Pending", show what is actually holding the money:
```
On hold — ₹2,000.00
These amounts are reserved for transactions in progress.

  Withdrawal to HDFC ••••4321    ₹2,000.00   Processing · started 09:14
  Expected to complete by 13:00 today.
```
This one sheet eliminates most "where is my money" support tickets.

## Multi-currency
- One card per currency, or a currency switcher with the active currency always visible.
- Never a converted "total" unless it is explicitly labelled as an indicative conversion with the rate and its timestamp.
- Each currency's transactions filter to that currency.

## Transaction preview list
- 5–10 most recent, with a clear "View all".
- Each row: counterparty/description, date, amount with direction, status.
- Pending/processing rows visually distinct — never styled as completed. -> `transaction-ui.md`

## Common mistakes
- One "Balance" number that is actually the total, so the user tries to spend held funds and gets an error.
- Pending credits included in the spendable balance.
- Gradient hero card with white text at 3:1 contrast.
- Balance abbreviated as `₹12.4K`.
- Six action buttons under the balance.
- No refresh and no "as of", so a stale value looks like a bug.
- Frozen account shown as a normal wallet, failing only at the point of payment.
- Currency totals summed across INR and USD.
- Balance visible in the app switcher screenshot with no privacy handling.

## Review checklist
- [ ] Hero balance is Available and explicitly labelled
- [ ] Held and pending shown when non-zero, with an explanation sheet
- [ ] No cross-currency summing
- [ ] "As of" time and refresh present
- [ ] Balance agrees with the transaction list; pending marked
- [ ] 3–4 labelled primary actions
- [ ] Restricted/frozen states surfaced with a resolution path
- [ ] Visibility toggle available; contrast verified
