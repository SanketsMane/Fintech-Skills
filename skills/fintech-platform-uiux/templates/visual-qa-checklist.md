# Visual QA — <screen / feature>

> Complete after rendering. Report honestly what was and was not verified.
> Reference: `../references/visual-qa.md`

**Rendered with:** <dev server / simulator / emulator / Storybook>
**Viewports:** **Themes:** **Date:**

---

## States
- [ ] Loading — skeleton matches final layout, no shift
- [ ] Empty — first use
- [ ] Empty — no results for filters
- [ ] Populated — typical
- [ ] Populated — single item
- [ ] Populated — many items (scroll, sticky headers, virtualization)
- [ ] Partial data
- [ ] Error — with retry
- [ ] Offline / stale
- [ ] Restricted / unverified / frozen
- [ ] Processing (money in flight) — non-dismissible, reference shown
- [ ] Success (terminal only)
- [ ] Failure — states whether money moved

## Data extremes
- [ ] Zero amount / zero balance
- [ ] Negative amount
- [ ] Very large amount — no truncation or overflow
- [ ] Smallest unit (0.01)
- [ ] 60+ character counterparty name
- [ ] Long reference id
- [ ] Longest status label
- [ ] Multiple currencies in one view
- [ ] Missing optional fields

## Layout
- [ ] 320 / 375 / 768 / 1024 / 1440
- [ ] No horizontal page scroll at any width
- [ ] Alignment consistent; amounts right-aligned and aligned to each other
- [ ] Spacing from the scale; grouping legible
- [ ] Nothing clipped or overlapping
- [ ] Safe areas respected (mobile)
- [ ] Keyboard open: focused field and primary action both visible

## Theme
- [ ] Light correct
- [ ] Dark correct — borders visible, status colours distinguishable, not inverted
- [ ] No theme flash
- [ ] Contrast measured in both themes

## Typography
- [ ] Tabular numerals on all amounts
- [ ] Hierarchy readable at a glance
- [ ] 200% zoom / largest OS font — reflows, no clipping

## Interaction
- [ ] Hover / press / focus-visible / disabled on every control
- [ ] Focus order logical, ring visible
- [ ] Button loading in place, width stable
- [ ] Double-tap does not double-submit
- [ ] Touch targets ≥44/48px

## Financial display
- [ ] Currency, precision, grouping correct
- [ ] Direction shown with sign + label, not colour alone
- [ ] Balance labels present (Available / On hold / Pending)
- [ ] Fee, tax and net itemized and summing exactly
- [ ] **Pending/processing distinct from success on every surface**
- [ ] Status vocabulary consistent with the rest of the product
- [ ] Reference ids present and copyable
- [ ] Timestamps unambiguous

---

## Issues found
| # | Issue | Where | Severity | Fixed? |
| --- | --- | --- | --- | --- |

## Not verified
| Item | Why |
| --- | --- |
