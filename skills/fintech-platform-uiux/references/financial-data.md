# Displaying Financial Data

## Purpose
Format money, dates, identifiers and statuses so they are read correctly the first time, every time.

## The single rule
**Never make the user guess what a number means.** Every number on screen must carry: what it is, which currency, which direction, and what state it is in.

## Money formatting

```
Correct:      ₹1,24,500.00      -₹1,250.00      +₹500.00       $1,250.00 USD
Wrong:        1250              ₹1250           1,250.5        ₹1.2K (on a balance)
```

Rules:
1. **Currency always present** — symbol, code, or both when ambiguity exists (`$` alone is ambiguous across USD/CAD/AUD/SGD).
2. **Fixed decimals per currency**: INR/USD/EUR 2, JPY 0, KWD 3. Never variable, never trimmed ("₹1,250.5" is wrong).
3. **Locale-correct grouping.** Indian: `1,24,500.00`. Western: `124,500.00`. Use `Intl.NumberFormat`, not string manipulation.
4. **Tabular numerals** everywhere. -> `typography.md`
5. **Direction explicit**: `+`/`−` prefix plus colour plus label. Never colour alone.
6. **Never abbreviate on a balance or a transaction amount.** `₹1.2M` is acceptable on a chart axis or an aggregate KPI, never on money the user can act on.
7. **Never round for display.** If storage says 1250.004, the display rule (and the storage) is wrong — escalate rather than hiding it.
8. **Format from exact values.** Never `Number(amount)` in the client on a decimal string. Format from the minor-unit integer or the exact decimal string sent by the API.

```ts
export function formatMoney(minor: bigint, currency: string, locale = 'en-IN') {
  const exp = CURRENCY_EXPONENT[currency] ?? 2;                  // never hardcode 100
  const units = Number(minor) / 10 ** exp;                       // safe for display ranges; use a decimal lib for large values
  return new Intl.NumberFormat(locale, {
    style: 'currency', currency,
    minimumFractionDigits: exp, maximumFractionDigits: exp,
  }).format(units);
}
```

## Balance labels
Never display a bare "Balance". Always:
- **Available** — spendable now
- **On hold** — reserved for in-flight operations
- **Pending** — incoming, not yet usable
- **Total / Ledger** — available + on hold

If more than one exists, show the primary one large and the others as secondary lines with a link to an explanation. -> `wallet-ui.md`

## Amount breakdown
Any amount composed of parts must show the parts before confirmation:
```
Amount                    ₹1,250.00
Platform fee                  ₹5.00
GST on fee                    ₹0.90
─────────────────────────────────────
You will receive          ₹1,244.10
```
Rules: components sum exactly to the total; the emphasized line is the one the user cares about (what they pay, or what they receive); no component hidden behind a tooltip.

## Dates and times
- Absolute with timezone for records: `14 Mar 2026, 09:21 IST`.
- Relative only for recent items: "2 hours ago", switching to absolute after ~24h.
- Never ambiguous numeric formats (`03/14` vs `14/03`) — use a month name.
- Show the timezone whenever a cutoff matters (settlement cycles, deadlines).

## Identifiers
- Reference id visible on every transaction detail, in a monospace font, with a copy button.
- Never show internal database ids; show the public reference.
- Do not truncate an id without a way to get the full value.

## Status display
Always three signals together: **colour + icon + text label**. Fixed mapping across the product. -> `color-system.md`, `transaction-ui.md`

## Percentages, rates and FX
- Show the rate and its timestamp: `1 USD = ₹83.42 · as of 14 Mar, 09:20 IST`.
- Show both the source and converted amounts.
- Interest and fee percentages with the basis stated ("2.5% of transaction amount").

## Common mistakes
- `amount.toFixed(2)` on a float, producing 1250.00 from 1249.995.
- Currency symbol hardcoded to `₹` or `$` in a multi-currency product.
- Western grouping for INR amounts in an Indian product.
- "Balance: 12,500" with no currency and no label.
- `₹1.2L` on an actionable balance.
- Trailing decimals trimmed inconsistently across screens.
- A total that does not equal the sum of the displayed lines (a rounding artefact leaking to the UI).
- Timestamps in server-local time with no timezone.
- Truncated reference id with no copy affordance.

## Review checklist
- [ ] Currency, precision and grouping correct per currency and locale
- [ ] Direction shown with sign + label, not colour alone
- [ ] Balances labelled by type
- [ ] Breakdowns itemized and summing exactly
- [ ] No abbreviation or rounding on actionable amounts
- [ ] Formatting driven by exact values from the API, not client float math
- [ ] Dates unambiguous with timezone where it matters
- [ ] Reference ids visible, copyable, untruncated
- [ ] Status shown with colour + icon + text
