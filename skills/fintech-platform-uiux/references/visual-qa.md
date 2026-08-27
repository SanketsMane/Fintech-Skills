# Visual QA

## Purpose
Actually look at the interface before calling it done. Compilation, type checks and passing tests prove none of the things that make a financial UI correct to a human.

## The rule
**A UI is unverified until it has been rendered and inspected.** If you cannot render it, say explicitly which states are unverified rather than implying they were checked.

## How to render
| Context | Method |
| --- | --- |
| Web | Run the dev server, open the route, resize; use Playwright/Puppeteer for automated screenshots |
| React Native | Expo/simulator/emulator; screenshot both platforms |
| Android | Emulator or device; test at multiple densities and font scales |
| iOS | Simulator or device; test Dynamic Type sizes |
| Component-level | Storybook or an equivalent harness, with a story per state |
| CI | Screenshot/visual regression tests on key screens |

If the project has a run/preview workflow, use it. Ask for a screenshot if you genuinely cannot render.

## The pass — every state, every theme, every size

### 1. States
- [ ] Loading (skeleton matches final layout, no shift)
- [ ] Empty — first use
- [ ] Empty — no results for filters
- [ ] Populated — typical
- [ ] Populated — one item
- [ ] Populated — very many items (scroll, virtualization, sticky headers)
- [ ] Error — request failed, with retry
- [ ] Partial — some data unavailable
- [ ] Offline / stale
- [ ] Restricted / unverified / frozen
- [ ] Processing (money in flight)
- [ ] Success (terminal)
- [ ] Failure (with money-moved clarity)

### 2. Data extremes
- [ ] Zero amount, and zero balance
- [ ] Negative amount
- [ ] Very large amount (₹99,99,99,999.99) — no truncation, no overflow
- [ ] Smallest unit (₹0.01)
- [ ] Long merchant/beneficiary name (60+ chars)
- [ ] Long reference id
- [ ] Longest status label
- [ ] Multiple currencies in one view
- [ ] Missing optional fields (no note, no counterparty name)

### 3. Layout
- [ ] 320px, 375px, 768px, 1024px, 1440px
- [ ] No horizontal page scroll at any width
- [ ] Alignment consistent; amounts right-aligned and aligned to each other
- [ ] Spacing from the scale; grouping legible
- [ ] Nothing clipped, nothing overlapping
- [ ] Safe areas respected on mobile; nothing under the notch or home indicator
- [ ] Keyboard open: focused field and primary action both visible

### 4. Theme
- [ ] Light theme correct
- [ ] Dark theme correct — not inverted, borders visible, status colours distinguishable
- [ ] No theme flash on load
- [ ] Contrast verified in both themes with a tool

### 5. Typography
- [ ] Tabular numerals on all amounts
- [ ] Hierarchy readable at a glance
- [ ] Text at 200% zoom / largest OS font — reflows, no clipping

### 6. Interaction
- [ ] Every interactive element has hover (where applicable), press, focus-visible and disabled states
- [ ] Focus order logical; focus ring visible
- [ ] Buttons show loading in place without width change
- [ ] Double-tap on the primary action does not double-submit
- [ ] Touch targets meet minimums

### 7. Financial correctness on screen
- [ ] Currency, precision and grouping correct
- [ ] Direction (+/−) shown with a sign and a label
- [ ] Balance labels present (Available / On hold / Pending)
- [ ] Fee, tax and net itemized where applicable and summing exactly
- [ ] Pending/processing visually distinct from success — **check this on every surface**
- [ ] Status vocabulary consistent with the rest of the product
- [ ] Reference ids present and copyable
- [ ] Timestamps unambiguous

## Reporting
Report what you actually did:
```
Visual QA performed
  Rendered:   /wallet, /wallet/withdraw, /transactions  (Chrome 375px & 1440px, light + dark)
  Verified:   loading, empty, populated, error, processing, success states
              long names, large amounts, zero balance
  Issues found and fixed: 3 (amount truncated at 375px; dark-mode border invisible;
                             success shown on processing state)
  Not verified: iOS rendering (no simulator available); screen-reader pass
```
Never claim a visual QA pass you did not perform.

## Common mistakes
- Declaring a UI done because the code compiles.
- Checking only the happy state with short, tidy test data.
- Testing only at one viewport width.
- Never opening dark mode.
- Not testing with a long name or a large amount — the two most common real-world breakages.
- Missing that pending renders like success on a secondary screen.
- Not opening the keyboard on mobile.
- Screenshot tests that only cover the default state.

## Review checklist
- [ ] All states rendered and inspected
- [ ] Data extremes tested
- [ ] All breakpoints checked, no horizontal scroll
- [ ] Both themes verified, contrast measured
- [ ] Interaction states complete
- [ ] Financial display rules verified on every surface
- [ ] What was and was not verified reported honestly
