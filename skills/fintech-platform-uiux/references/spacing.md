# Spacing

## Purpose
Create rhythm and grouping so a dense financial interface stays readable without wasting screen space.

## Principles
- Spacing communicates relationships. Related things sit close; unrelated things sit far apart.
- Consistent spacing is most of what makes an interface look professionally made.
- Whitespace goes **between** groups, not inside every element. Padding everything equally destroys hierarchy.

## The scale
4px base, geometric-ish progression:
```
0:0  1:4  2:8  3:12  4:16  5:20  6:24  8:32  10:40  12:48  16:64
```
Nothing outside the scale. If you need 13px, the design is wrong or the scale needs a considered addition.

## Application defaults

| Context | Spacing |
| --- | --- |
| Between label and its input | 6–8px (`2`) |
| Between form fields | 16–20px (`4`–`5`) |
| Between form sections | 32px (`8`) with a divider or heading |
| Inside a card | 16px mobile / 20–24px desktop |
| Between cards | 12–16px |
| Between page sections | 24–32px mobile / 32–48px desktop |
| List row vertical padding | 12–14px (48–56px row height) |
| Table cell padding | 12px vertical / 16px horizontal |
| Page horizontal margin | 16px mobile / 24px tablet / 32px+ desktop |
| Icon to adjacent text | 8px |
| Button internal padding | 10–12px vertical / 16–20px horizontal |
| Between stacked buttons | 12px |

## Rules

1. **Proximity encodes grouping.** The gap inside a group must be visibly smaller than the gap between groups — roughly a 1:2 ratio.
2. **Vertical rhythm over decoration.** Prefer spacing and a heading to a card wrapper for grouping. -> `cards.md`
3. **One spacing direction.** Apply margin consistently (e.g. bottom-only, or use a `Stack` with a gap) so margins never collapse unpredictably.
4. **Use gap, not margins on children**, in flex/grid layouts.
5. **Do not pad to fill.** Empty space is fine; stretched components to fill a row are not.
6. **Respect safe areas and keyboard insets** on mobile in addition to the layout scale. -> `mobile.md`
7. **Touch targets 44×44 (iOS) / 48×48 (Android) minimum**, achieved with padding rather than by enlarging the visual element. -> `accessibility.md`
8. **Dense lists stay dense.** A transaction list is for scanning; 80px rows with 24px padding means three transactions per screen.

## Layout spacing for financial screens
```
Page
├─ 24px  Page header (title + primary action)
├─ 24px  Balance / summary block
├─ 32px  ── section boundary ──
├─ 16px  Section heading
├─  8px  Filter bar
├─  0px  List (rows self-space at 12–14px vertical padding, separated by 1px borders)
└─ 32px  Next section
```

## Common mistakes
- Arbitrary values (`13px`, `17px`, `22px`) scattered across files.
- Equal spacing everywhere, so no grouping is perceptible.
- Huge padding on mobile, reducing content to two rows per screen.
- Margin on both the parent and the child, doubling unpredictably.
- Collapsing margins in CSS producing unexpected gaps.
- Touch targets smaller than the minimum because the icon was 16px and had no padding.
- Nesting cards inside cards, each with its own padding, stacking 48px of dead space.
- Different horizontal page margins on different screens of the same app.

## Review checklist
- [ ] All spacing from the scale; no arbitrary values
- [ ] Intra-group gaps visibly smaller than inter-group gaps
- [ ] Consistent page margins across all screens
- [ ] List rows dense enough to scan
- [ ] Gap used in flex/grid rather than child margins
- [ ] Touch targets meet platform minimums via padding
- [ ] Safe areas and keyboard insets handled on mobile
