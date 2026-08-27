# Settlement UI

## Purpose
Show merchants and partners exactly what they are owed, when it arrives, and how the number was derived — so the figure is never disputed.

## The core requirement
**Every settlement figure must be explainable line by line.** A merchant who cannot reconcile your number with their own records stops trusting the platform, and support cannot resolve it without the breakdown.

## Screens

**Settlement overview**
```
  Next settlement            ₹1,24,500.00   on 15 Mar (T+1)
  Currently accumulating     ₹42,100.00     since 14 Mar 00:00 IST

  Recent settlements
  ├ 14 Mar   ₹1,18,200.00   Paid       UTR 4023...871   → 
  ├ 13 Mar   ₹96,750.00     Paid       UTR 4021...553   → 
  └ 12 Mar   ₹1,02,300.00   Processing                  → 
```

**Settlement detail — the breakdown that prevents disputes**
```
  Settlement for 13 Mar 2026 · Cycle 13 Mar 00:00 – 14 Mar 00:00 IST

  Gross collections        (412 txns)      ₹1,05,600.00
  Refunds                  (7 txns)           −₹4,200.00
  Chargebacks              (1)                −₹1,500.00
  Platform fee             (2.0%)             −₹2,000.00
  GST on fee               (18%)                −₹360.00
  Rolling reserve          (5%, released 12 Apr) −₹5,280.00
  Adjustments              (prior cycle)         +₹4,490.00
  ────────────────────────────────────────────────────────
  Net settled                                ₹96,750.00

  Paid to      HDFC Bank ••••4321
  UTR          4021...553              [copy]
  Paid at      14 Mar 2026, 11:04 IST
  [ Download statement (PDF) ] [ Export transactions (CSV) ]
```

## Rules

1. **Every component of the net is a visible line** — gross, refunds, chargebacks, fees, taxes, reserves, adjustments. Nothing bundled into "deductions".
2. **Each line links to its underlying transactions.** Clicking "Refunds (7)" shows those seven.
3. **The cycle window is explicit, with timezone.** "13 Mar" is ambiguous; "13 Mar 00:00 – 14 Mar 00:00 IST" is not.
4. **Show the bank reference (UTR/transfer id)** once paid, copyable — merchants reconcile with it.
5. **Reserves show the release date**, or they read as an unexplained deduction.
6. **Adjustments name their origin** ("correction from 09 Mar cycle") and link to it.
7. **Negative net is displayed honestly** with an explanation of how it is recovered, not hidden or shown as zero.
8. **On-hold settlements state the reason and the resolution path** (KYC incomplete, risk review, bank details unverified). -> `permission-states.md`
9. **Statements are generated from the stored settlement components**, so a downloaded statement can never disagree with the screen.
10. **Export is available and complete** — CSV of the underlying transactions with the settlement id, for the merchant's accounting.

## Status vocabulary
`Calculated` → `Approved` → `Processing` → `Paid` · plus `On hold`, `Failed`.
Same colour+icon+label system as everywhere else. -> `color-system.md`

## Timing communication
- Show the settlement schedule plainly: "T+1 business days, excluding bank holidays".
- Show the next settlement date and the cut-off time for the current cycle.
- When a settlement is delayed, say so proactively with a reason and a revised estimate.

## Common mistakes
- A single net number with no breakdown.
- "Deductions ₹7,640" as one opaque line.
- No timezone on the cycle, so merchants near midnight see transactions in the "wrong" settlement.
- Reserve deducted with no release date shown.
- No UTR, making bank reconciliation impossible.
- Statement generated from a live query, so it changes after later refunds.
- Negative settlement displayed as ₹0.00.
- On-hold settlements with no reason.
- Export limited to 100 rows with no pagination or async job for large exports.

## Review checklist
- [ ] Every net component itemized and linked to its transactions
- [ ] Cycle window explicit with timezone and cut-off
- [ ] Bank reference visible and copyable once paid
- [ ] Reserves show release dates; adjustments name their origin
- [ ] Negative and on-hold settlements handled explicitly with reasons
- [ ] Statements generated from stored components, immutable
- [ ] Complete export available, including large ranges
- [ ] Status vocabulary consistent with the rest of the product
