# Dashboards

## Purpose
Give a user or operator the state of their money in one screen, ordered by what they need to act on.

## The priority order
Design top-down in this sequence. Anything that does not fit a level does not belong above it.

```
1. Money position       balance / available / today's net
2. Things needing action alerts, failed payouts, KYC pending, disputes, low balance
3. Primary actions      the 2–4 things this user does most
4. Current status       in-flight transactions, pending settlements
5. Recent activity      last 5–10 transactions with a link to all
6. Trends/analytics     only if they change a decision
```

## Rules

1. **Answer "how much do I have" above the fold**, with the correct balance label.
2. **Alerts before analytics.** A failed payout matters more than a 30-day chart.
3. **Every metric must answer a question someone actually asks.** If nobody acts on it, remove it.
4. **Comparison, not just a number.** "₹2.4L today" means little; "₹2.4L today · +12% vs last Tuesday" means something.
5. **No more than 4–6 top-level metrics.** Beyond that, nothing is prioritized.
6. **Charts answer one question each** and state the headline number in text as well. -> `charts.md`
7. **Pending and settled are visually distinct** in every figure, including totals.
8. **Every tile links somewhere** — the detail behind the number.
9. **Real-time only where it matters** (in-flight payments); otherwise show "as of" and a refresh control. Constantly-changing numbers are distracting and imply instability.
10. **Empty and new-user states are designed**, with a real first action rather than a zeroed dashboard. -> `empty-states.md`

## By audience

**Consumer wallet**
```
[ Available balance — hero ]  [ Pending ₹X ]
[ Add money ] [ Send ] [ Pay bills ] [ Scan ]
[ ! Complete KYC to raise your limit → ]
[ Recent activity (5) → View all ]
```

**Merchant**
```
[ Today's collections | Pending settlement | Settled this month | Refunds ]
[ ! 2 payouts failed — action needed → ]
[ Next settlement: ₹1,24,500 on 15 Mar → ]
[ Collections over 14 days — one chart ]
[ Recent transactions → ]
```

**Admin/ops**
```
[ Success rate 24h | Volume | Failed txns | Open exceptions | Unreconciled value ]
[ ! Reconciliation exceptions ageing > 24h (7) → ]
[ Provider health: PSP-A ok · PSP-B degraded ]
[ Queue depth · DLQ · stuck transactions ]
```
An ops dashboard exists to surface work; if it does not tell someone what to do next, it is decoration.

## Metric tile anatomy
```
┌─────────────────────────────┐
│ Pending settlement          │  label (sm, muted)
│ ₹1,24,500.00                │  value (xl, semibold, tabular)
│ 12 transactions · 15 Mar    │  context (xs, muted)
│ ↗ +12% vs last week         │  comparison, with direction
└─────────────────────────────┘
```
Every tile: label, value, context, and where useful a comparison. No tile without context.

## Common mistakes
- Twelve tiles of equal weight, so nothing is prioritized.
- A big chart above the balance.
- KPIs with no comparison or timeframe.
- "Total transactions: 1,247" — a count nobody acts on.
- Pending amounts folded into a settled total, overstating available money.
- A dashboard that requires 8 API calls and shows nothing for 4 seconds. -> `loading.md`
- Dense analytics for a consumer who wants their balance and a send button.
- Auto-refreshing numbers that flicker while the user is reading.
- Zeroed dashboard for a new user with no guidance.

## Review checklist
- [ ] Money position first, correctly labelled, above the fold
- [ ] Actionable alerts above analytics
- [ ] ≤6 top-level metrics, each with context and where useful a comparison
- [ ] Pending vs settled visually separated everywhere
- [ ] Every tile links to detail
- [ ] Charts answer a specific question and state the number in text
- [ ] Loading and empty states designed
- [ ] "As of" time shown; refresh behaviour deliberate
