# Frontend Performance

## Purpose
Make the interface fast where it matters — the balance, the transaction list and the payment action — because slow financial software reads as unreliable financial software.

## Targets
| Metric | Target |
| --- | --- |
| First contentful paint | < 1.5s on a mid-tier device / 4G |
| Balance visible | < 1s after authentication |
| Time to interactive | < 3s |
| Interaction response | < 100ms acknowledgement |
| List scroll | 60fps with virtualization |
| Bundle (web, initial JS) | < 200KB gzipped for the authenticated shell |
| Mobile cold start | < 2s to interactive |

## Rules

1. **Prioritize by user need, not by fetch speed.** Balance first, actions second, list third, analytics last. -> `loading.md`
2. **Virtualize long lists.** A 5,000-row transaction table must render ~20 rows.
3. **Paginate server-side with cursors.** Never fetch a full transaction history to filter client-side. -> `tables.md`
4. **Code-split by route**, and lazy-load heavy dependencies (charting, PDF generation, date pickers) so they do not block the first paint.
5. **Debounce search and filter input**; cancel superseded requests.
6. **Cache reference data** (currencies, banks, categories) aggressively; **never cache balances as authoritative**. -> `../../fintech-engineer/references/caching.md`
7. **Avoid layout thrash**: batch DOM reads and writes; animate transform/opacity only. -> `motion.md`
8. **Optimize images**: modern formats, correct dimensions, lazy loading below the fold. KYC document previews should be downscaled client-side before upload.
9. **Measure on a real low-end device on a throttled network**, not on a development machine.
10. **Watch the third-party budget.** Analytics, session replay, chat widgets and tag managers are frequently the largest performance cost on a financial dashboard — and the largest privacy risk. -> `../../fintech-engineer/references/pii-protection.md`

## Common heavy spots in fintech UIs
| Problem | Fix |
| --- | --- |
| Full transaction history loaded on mount | Cursor pagination, virtualization |
| Chart library in the main bundle | Dynamic import on the dashboard route only |
| Re-render of the whole list on a single row update | Stable keys, memoization, normalized state |
| Money formatting recreating `Intl.NumberFormat` per row | Create the formatter once per currency/locale and reuse |
| Every dashboard tile fetching independently | Batch or parallelize with a single loading orchestration |
| Polling every second for transaction status | Exponential backoff, or push/websocket |
| Large icon or font sets | Subset; import only used icons |
| Session replay recording everything | Scope it, mask financial fields, or drop it |

```ts
// formatter reuse - a measurable win in long lists
const formatters = new Map<string, Intl.NumberFormat>();
export function money(minor: bigint, currency: string, locale: string) {
  const key = `${locale}:${currency}`;
  let f = formatters.get(key);
  if (!f) { f = new Intl.NumberFormat(locale, { style: 'currency', currency }); formatters.set(key, f); }
  return f.format(Number(minor) / 10 ** (CURRENCY_EXPONENT[currency] ?? 2));
}
```

## Mobile-specific
- Use `FlatList`/`LazyColumn` with stable keys and `getItemLayout` where possible.
- Avoid heavy work on the JS thread during animation; use native drivers.
- Keep the app bundle small — install size affects conversion, particularly in markets with limited storage.
- Preload only what the first screen needs.
-> `mobile.md`

## Measurement
- Track real-user metrics (Core Web Vitals on web; startup and frame metrics on mobile), not just lab numbers.
- Set a performance budget in CI and fail the build when the bundle exceeds it.
- Profile before optimizing; the bottleneck is rarely where it is assumed to be.

## Common mistakes
- Optimizing render performance while the API takes 3 seconds.
- Loading the entire transaction history to compute a total that the server should provide.
- Rendering 2,000 rows and relying on the browser.
- New `Intl.NumberFormat` per row per render.
- Charting library, PDF library and date library all in the initial bundle.
- Polling status every second for hundreds of clients.
- Testing only on a flagship device on wifi.
- Session replay and three analytics SDKs on the payment page.
- No performance budget, so the bundle grows unnoticed.

## Review checklist
- [ ] Balance and primary action prioritized in load order
- [ ] Long lists virtualized; server-side cursor pagination
- [ ] Route-level code splitting; heavy libraries lazy-loaded
- [ ] Formatters and expensive objects reused
- [ ] Reference data cached; balances never cached as authoritative
- [ ] Status updates use backoff or push, not tight polling
- [ ] Third-party scripts audited for cost and privacy
- [ ] Measured on a low-end device on a throttled network
- [ ] Performance budget enforced in CI
