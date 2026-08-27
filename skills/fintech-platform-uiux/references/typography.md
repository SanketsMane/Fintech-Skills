# Typography

## Purpose
Make financial text scannable and numbers unmistakable.

## Principles
- Numbers are the most important text on the screen. Everything else supports them.
- Hierarchy comes from size, weight and colour — in that order. Not from decoration.
- Fewer sizes and weights make a product look more professional, not less.

## Rules

1. **Tabular (monospaced) figures for every number in a column or a comparison.** Without them, digits shift width and columns misalign.
   ```css
   .amount { font-variant-numeric: tabular-nums; font-feature-settings: "tnum" 1; }
   ```
   In React Native: `fontVariant: ['tabular-nums']`. On Android, use a font that supports it or a monospaced numeral font.
2. **Never justify text**; never centre long text. Amounts are right-aligned in tables, left-aligned in cards.
3. **Minimum body size 15–16px on mobile, 14–15px on desktop.** Never below 12px for anything a user must read; never below 11px for anything at all.
4. **Line height 1.4–1.5 for body**, 1.2–1.3 for headings and amounts.
5. **Line length 60–75 characters** for paragraphs. Financial explanations are read, not scanned.
6. **Weight for hierarchy, not colour alone.** Semibold (600) for the primary number; regular (400) for supporting text.
7. **Maximum three weights and six sizes** in the whole product.
8. **Currency symbol slightly smaller or lighter** than the number when the number is the hero; never larger.
9. **Never truncate an amount, an id or a status.** Truncate names and descriptions with an ellipsis and a full value on hover/long-press.
10. **Respect the platform's dynamic type / font scaling.** Test at 200%; the layout must reflow, not clip.

## Scale

| Token | Size | Weight | Use |
| --- | --- | --- | --- |
| `display` | 32–40px | 600 | The one hero balance on a wallet home |
| `xl` | 24px | 600 | Page title, transaction detail amount |
| `lg` | 20px | 600 | Section heading, card amount |
| `md` | 17px | 500/600 | List row amount, subheading |
| `base` | 15px | 400 | Body, labels, list primary text |
| `sm` | 13px | 400 | Secondary text, metadata, helper |
| `xs` | 12px | 500 | Badges, table headers, overline |

Use one `display` per screen at most.

## Font choice
- **System stack by default** — it renders best, loads instantly, and respects accessibility settings:
  ```css
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  ```
- If a brand font is required, it must have: a full weight range, tabular figures, good digit distinguishability (1/l/I, 0/O), and a fallback stack. Verify the numerals before committing.
- Never use a display/decorative font for numbers.
- Load at most two families and only the weights actually used.

## Number formatting typography
```
Hero balance:      ₹1,24,500.00     display / 600 / tabular
Row amount:        −₹1,250.00       md / 600 / tabular / semantic colour
Secondary amount:   ₹1,250.00       sm / 400 / tabular / muted
Currency code:      INR              xs / 500 / muted
```
Group separators follow the locale (Indian grouping differs from Western). -> `localization.md`

## Common mistakes
- Proportional figures in a transaction table, so decimal points do not line up.
- Six font sizes on one screen, none of them intentional.
- 13px body text on mobile "to fit more in".
- Bold everywhere, so nothing stands out.
- Currency symbol larger than the amount.
- Amount truncated with an ellipsis in a narrow column.
- Custom font without tabular numerals, chosen for the logo not the data.
- Ignoring OS font scaling, causing clipped text for users who need larger type.

## Review checklist
- [ ] Tabular numerals on every amount
- [ ] Amounts right-aligned in tables, never truncated
- [ ] Scale limited to ~6 sizes and ~3 weights
- [ ] Body text ≥ 15px on mobile; nothing critical below 12px
- [ ] Line height and line length comfortable for explanatory text
- [ ] One display-size element per screen at most
- [ ] Font stack includes system fallbacks; digits are unambiguous
- [ ] Layout tested at 200% font scaling
