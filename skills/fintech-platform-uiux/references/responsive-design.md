# Responsive Design

## Purpose
Make a financial product work properly on every screen it will actually be used on — not by shrinking, but by re-laying-out.

## Breakpoints
```
xs   < 480px    small phones
sm   480–767    phones
md   768–1023   tablets, small laptops
lg   1024–1439  laptops
xl   ≥ 1440     desktops, wide monitors
```
Design mobile-first, then add. Test at 320px width — it still exists.

## Rules

1. **Re-layout, do not shrink.** Tables become cards or stacked rows; sidebars become drawers; multi-column forms become single-column.
2. **Financial tables need a mobile strategy**, chosen explicitly:
   - **Stacked rows** (best default): each transaction becomes a two-line row — description + date on the left, amount + status on the right.
   - **Priority columns**: show date, description, amount; hide the rest behind a detail view.
   - **Horizontal scroll**: acceptable only for genuinely tabular admin data, with the first column frozen and a visible scroll affordance.
   -> `tables.md`
3. **Never hide financial information at small sizes** without a way to reach it. Hiding a fee column on mobile is a defect, not responsiveness.
4. **Touch targets ≥44px on any touch device**, including tablets and touch laptops.
5. **Single-column forms below `md`.** Two-column forms are hard to scan even on desktop; on mobile they are unusable.
6. **Content max-width on large screens** so a transaction table does not stretch to 2560px.
7. **Test both orientations** on tablets; landscape phones matter for data entry.
8. **Respect zoom and font scaling** — layouts must reflow at 200% browser zoom without horizontal scrolling of the page. -> `accessibility.md`
9. **Wide content scrolls inside its own container**, never the page body.
10. **Test with real values**: long merchant names, large amounts, long reference ids, and the longest status label.

## Component behaviour by breakpoint

| Component | Mobile | Tablet | Desktop |
| --- | --- | --- | --- |
| Navigation | Bottom tabs | Rail or tabs | Sidebar |
| Table | Stacked rows | Priority columns | Full table |
| Filters | Bottom sheet | Drawer or inline | Inline bar |
| Detail view | Full screen | Sheet or split | Side panel or page |
| Form | Single column | Single column | Single or 2-col with grouping |
| Primary action | Fixed bottom, full width | Inline | Page header, right |
| Chart | Simplified, fewer series | Standard | Full with legend |
| Modal | Bottom sheet | Centred modal | Centred modal |

## Implementation notes
```css
/* container queries where supported - the component adapts to its slot, not the viewport */
.transaction-list { container-type: inline-size; }
@container (max-width: 520px) { .transaction-row { grid-template-areas: "desc amount" "meta status"; } }

/* wide content scrolls inside itself */
.table-wrap { overflow-x: auto; -webkit-overflow-scrolling: touch; }
```
Prefer relative units and `clamp()` for type: `font-size: clamp(15px, 1.2vw, 17px)`.

React Native: `useWindowDimensions()` rather than a module-scope `Dimensions.get()` snapshot, which is wrong after rotation and on foldables.

## Common mistakes
- One layout, scaled down, with 11px text on mobile.
- Horizontal page scroll caused by a fixed-width table or an unbounded amount.
- Fee/tax columns hidden on mobile with no detail view.
- `Dimensions.get('window')` captured once, breaking on rotation and split-screen.
- Hover-only interactions (tooltips, row actions) with no touch equivalent.
- Desktop modal rendered as a tiny centred box on a phone instead of a bottom sheet.
- Testing only at exactly 375px and 1440px.
- Fixed heights that clip when the OS font size is increased.

## Review checklist
- [ ] Tested at 320, 375, 768, 1024, 1440
- [ ] Tables have an explicit mobile strategy; no data hidden without access
- [ ] No horizontal page scroll at any width
- [ ] Touch targets ≥44px on touch devices
- [ ] Single-column forms on small screens
- [ ] Content max-width on large screens
- [ ] Hover-only affordances have touch equivalents
- [ ] Long values, large amounts and long names tested
- [ ] Works at 200% zoom / large OS font
