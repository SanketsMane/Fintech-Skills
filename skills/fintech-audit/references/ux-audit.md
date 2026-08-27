# UI/UX Audit

## Purpose
Assess whether the interface communicates financial state truthfully and whether users can be misled into a costly mistake. A UX defect in fintech is a financial defect.

## The findings that matter most
Rank by the cost of the user's misunderstanding:

| Finding | Severity |
| --- | --- |
| A processing transaction rendered as successful | **HIGH** |
| Balance shown without a label, so held/pending funds appear spendable | HIGH |
| Fees not shown before the user commits | HIGH |
| No verified recipient name before an irreversible transfer | HIGH |
| Error that does not say whether money moved | HIGH |
| Retry offered on an unknown-outcome transaction | HIGH |
| Double-submit possible on a payment action | HIGH |
| Amounts truncated, abbreviated or rounded where the user acts on them | HIGH |
| Currency missing or ambiguous | HIGH |
| Status conveyed by colour alone | MEDIUM |
| No reference id on transactions or errors | MEDIUM |
| Financial data hidden on mobile with no detail view | MEDIUM |
| Loading/empty/error states missing | MEDIUM |
| Contrast failures on financial values | MEDIUM |
| Inconsistent status vocabulary between screens | MEDIUM |
| Session expiry discarding entered payment data | MEDIUM |

## Method

### 1. Inventory the money surfaces
Every screen and component that displays an amount, a balance or a status: wallet home, transaction list, transaction detail, checkout, payout, settlement, receipts, notifications, exports, admin views, widgets.

### 2. Check the status treatment on **every** one
The most common real defect is that the main list handles pending correctly while a dashboard widget, a notification or a receipt does not. Verify each surface independently. -> `../../fintech-platform-uiux/references/transaction-ui.md`

### 3. Check money formatting consistency
```bash
grep -rniE "toFixed|Intl\.NumberFormat|formatMoney|formatCurrency|₹|\\$" src/ | head -40
```
Look for components that bypass the shared formatter. Every bypass is a place where precision, currency or grouping can differ.

### 4. Walk the critical flows as a user
For payment, transfer, payout, refund and KYC:
- Is there a review step before an irreversible action?
- Are fee, net and timing shown before commitment?
- Does the button state the amount?
- Is the processing state honest and non-dismissible?
- Does the success state only appear on terminal success?
- Does the failure state say whether money moved and what to do?
- Does back after success return to an armed confirmation?

### 5. Check the state coverage
For each data surface: loading, empty (first use), empty (no results), error, partial, offline/stale, restricted. Missing states are findings.

### 6. Accessibility pass
Contrast in both themes, colour independence, focus visibility, labelled inputs, announced errors, touch target sizes, reduced motion. -> `../../fintech-platform-uiux/references/accessibility.md`

### 7. Responsive and platform pass
Small widths, long values, large amounts, long names, large OS font, dark mode, safe areas, keyboard.

## Evidence for UX findings
UX findings need evidence too. Use:
- A screenshot, if you can render the UI.
- The component code showing the defect (e.g. a status badge that maps both `PROCESSING` and `SUCCEEDED` to the success style).
- The specific data condition that triggers it ("with a 60-character merchant name at 375px").

```tsx
// evidence example - transaction.badge.tsx:34
const style = status === 'FAILED' ? styles.error : styles.success;   // PROCESSING renders as success
```

## Rules
1. Frame findings by user consequence and money risk, not by aesthetic preference.
2. "It looks generic" is not a finding unless you can tie it to legibility, hierarchy or trust. Report visual-quality observations at INFO with specifics.
3. Check every surface, not just the primary screen.
4. Verify against real data extremes, not the demo data.
5. Distinguish "missing state" (a defect) from "state exists but is plain" (an improvement).

## Common mistakes
- Listing subjective design preferences as findings.
- Auditing only the main screens and missing widgets, receipts and notifications.
- Not testing long names, large amounts and zero values.
- Never opening dark mode.
- Reporting contrast issues without measuring.
- Missing that an error message fails to state whether money moved — the highest-value UX finding in most fintech products.

## Checklist
- [ ] Every money surface inventoried and checked for status treatment
- [ ] Formatting consistency verified; bypasses of the shared formatter identified
- [ ] Critical flows walked end to end, including failure paths
- [ ] Review step, fee visibility and irreversibility messaging verified
- [ ] All data-surface states present
- [ ] Accessibility measured, not estimated
- [ ] Data extremes and small widths tested
- [ ] Both themes checked
- [ ] Findings tied to user and money consequences, with evidence
