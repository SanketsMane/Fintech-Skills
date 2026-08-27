# Layout

## Purpose
Structure a financial screen so the most important information is found first and the primary action is unmistakable.

## Principles
- Every screen has **one** job. Identify it, give it the top-left (or top-centre on mobile) position and the strongest visual weight.
- Reading order is F-shaped on desktop, top-down on mobile. Put the money where the eye lands first.
- Alignment does more for perceived quality than any amount of styling.

## Rules

1. **One primary action per screen**, visually dominant, in a predictable position (bottom of a mobile form, top-right of a desktop page header).
2. **Establish a clear hierarchy of three levels** — hero, supporting, detail. Anything beyond three is noise.
3. **Align to a grid.** Everything left-aligned to the same edge unless there is a reason. Amounts right-aligned in columns.
4. **Content max-width on desktop** (~1100–1280px) so lines and tables do not stretch across a 27" monitor.
5. **Predictable page structure** across the product: header (title + action), filters/summary, content, pagination.
6. **Sticky where it helps**: table headers, the running total in a form, the primary action in a long mobile flow. Never sticky decorative headers eating 30% of a phone screen.
7. **Do not centre-align data screens.** Centre only for empty states, single-focus flows (OTP entry) and confirmations.
8. **Group with spacing and headings before reaching for cards.** -> `cards.md`
9. **Vertical order on mobile follows importance**, not desktop column order. Do not simply stack a desktop layout.
10. **Reserve space for values that will appear** so content does not jump when data loads. -> `skeletons.md`

## Standard layouts

**Wallet / account home (mobile)**
```
[ header: greeting + notification ]
[ BALANCE — hero, with label "Available" and secondary "Pending ₹X" ]
[ 3–4 primary actions as a row of labelled icon buttons ]
[ alerts / KYC prompt if any ]
[ "Recent activity" + list of 5 + "View all" ]
```

**Transaction list (desktop)**
```
[ Page header: "Transactions"          [Export] [Filters] ]
[ Summary strip: count · total in · total out · pending  ]
[ Filter bar: date range · status · type · search        ]
[ Table: Date | Description | Reference | Status | Amount(right) ]
[ Cursor pagination                                       ]
```

**Payment / transfer flow**
```
Step 1 Recipient  ->  Step 2 Amount  ->  Step 3 Review  ->  Result
                                         (fees, net, source — the last chance to catch an error)
```
Never skip the review step for irreversible transfers. -> `confirmation.md`

**Dashboard** -> `dashboard.md`

## Density
| Screen type | Density |
| --- | --- |
| Transaction/statement lists | Compact — 48–56px rows |
| Forms | Comfortable — 16–20px between fields |
| Dashboards | Mixed — dense data, generous section gaps |
| Onboarding / KYC | Spacious — one decision per screen |
| Admin consoles | Compact — power users scan |

## Common mistakes
- Two or three buttons of equal prominence, so the primary action is unclear.
- A hero card that takes 60% of the mobile viewport, pushing the transaction list below the fold.
- Desktop layout linearised onto mobile with no reordering.
- Full-width tables on a wide monitor, making rows hard to track.
- Content that shifts as data arrives.
- Filters below the data they filter.
- Sticky headers, sticky filters and a sticky CTA together, leaving a small scrolling window.
- Ragged alignment between a label column and a value column.

## Review checklist
- [ ] The screen's single job is obvious within two seconds
- [ ] One primary action, consistently positioned
- [ ] Three levels of hierarchy, no more
- [ ] Alignment consistent; amounts right-aligned in columns
- [ ] Max-width applied on desktop
- [ ] Mobile order reflects importance, not desktop columns
- [ ] No layout shift on data load
- [ ] Sticky elements justified and bounded
