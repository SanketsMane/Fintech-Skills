# Skeletons

## Purpose
Fill the waiting gap with a preview of the real layout, so the interface feels fast and nothing jumps when data arrives.

## Rules

1. **Match the real layout exactly** — same dimensions, same row heights, same number of columns, same spacing. A skeleton that differs from the result causes a visible jump, which is worse than a spinner.
2. **Skeleton the shape, not the content.** Grey blocks for text lines and amounts; do not fake numbers or show placeholder amounts like `₹0.00`, which users may read as real.
3. **Show a realistic count** — 5–8 skeleton rows for a list, not 20.
4. **Subtle animation only**: a slow shimmer or a gentle pulse, 1.5–2s cycle. Fast or high-contrast animation is distracting and can be uncomfortable.
5. **Respect `prefers-reduced-motion`** — fall back to a static tint. -> `accessibility.md`
6. **Use for 300ms–3s.** Below that, nothing; above that, an explanatory message.
7. **Never skeleton a money value in a way that implies data.** A grey bar is fine; a formatted placeholder amount is not.
8. **Do not skeleton the whole page** when part of it is already available (a cached balance, a static header).
9. **Announce the loading state** for assistive technology; the visual skeleton means nothing to a screen reader.
10. **Fade in the real content**, do not swap abruptly — 120–180ms is enough.

## Where skeletons help most
- Transaction lists (the classic case).
- Dashboard metric tiles.
- Transaction detail views.
- Tables in admin consoles.
- Chart areas (a bounded grey block, not a fake chart shape).

## Where they do not
- Fast operations (< 300ms).
- Empty results — that is an empty state, not a loading state. -> `empty-states.md`
- Errors — do not leave skeletons shimmering after a failed request; switch to the error state. -> `error-states.md`
- The result of a user action, which should show a spinner on the action itself.

## Implementation
```tsx
function TransactionRowSkeleton() {
  return (
    <div className="row" aria-hidden="true" style={{ height: 64 }}>   {/* exact final height */}
      <div className="sk-circle" style={{ width: 36, height: 36 }} />
      <div style={{ flex: 1 }}>
        <div className="sk-line" style={{ width: '45%', height: 15 }} />
        <div className="sk-line" style={{ width: '28%', height: 13, marginTop: 6 }} />
      </div>
      <div style={{ textAlign: 'right' }}>
        <div className="sk-line" style={{ width: 82, height: 15 }} />
        <div className="sk-line" style={{ width: 60, height: 13, marginTop: 6 }} />
      </div>
    </div>
  );
}

// container announces to AT
<div role="status" aria-live="polite" aria-busy="true">
  <span className="sr-only">Loading transactions</span>
  {Array.from({ length: 6 }, (_, i) => <TransactionRowSkeleton key={i} />)}
</div>
```
```css
.sk-line, .sk-circle {
  background: linear-gradient(90deg, var(--sk-base) 25%, var(--sk-highlight) 37%, var(--sk-base) 63%);
  background-size: 400% 100%;
  animation: shimmer 1.6s ease-in-out infinite;
  border-radius: 4px;
}
@keyframes shimmer { 0% { background-position: 100% 0 } 100% { background-position: -100% 0 } }
@media (prefers-reduced-motion: reduce) {
  .sk-line, .sk-circle { animation: none; background: var(--sk-base); }
}
```
Define `--sk-base` and `--sk-highlight` per theme so skeletons are correct in dark mode. -> `dark-mode.md`

## Common mistakes
- Skeleton rows 48px tall, real rows 72px — the list jumps and the user loses their place.
- Twenty skeleton rows for a list that returns three items.
- Placeholder text like "₹0.00" or "Loading..." inside the skeleton.
- Shimmer that keeps running after an error.
- High-contrast fast pulse that is visually uncomfortable.
- Skeletons in dark mode using light-mode greys, appearing as bright bars.
- Skeleton for the entire page including the header and navigation, which are static.
- No live-region announcement.

## Review checklist
- [ ] Dimensions match the real content exactly; no layout shift
- [ ] Realistic item count
- [ ] No fake values or placeholder amounts
- [ ] Subtle animation; reduced-motion respected
- [ ] Theme-aware colours
- [ ] Replaced by empty/error states as appropriate, never left running
- [ ] Loading announced to assistive technology
- [ ] Content fades in on arrival
