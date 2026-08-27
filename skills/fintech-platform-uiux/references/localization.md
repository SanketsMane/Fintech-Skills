# Localization

## Purpose
Present money, dates, numbers and language correctly for the user's locale — where a formatting mistake is a correctness mistake.

## Rules

1. **Currency formatting is locale-aware and currency-aware**, and the two are different: an Indian user viewing USD sees `$1,250.00`, not `₹` and not Indian grouping on a dollar amount.
   ```ts
   new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR' }).format(124500)  // ₹1,24,500.00
   new Intl.NumberFormat('en-IN', { style: 'currency', currency: 'USD' }).format(1250)    // $1,250.00
   ```
2. **Never hardcode a currency symbol.** `₹` or `$` in a template is a bug waiting for the second market.
3. **Decimal places come from the currency**, not the locale: JPY 0, INR/USD 2, KWD 3. -> `financial-data.md`
4. **Grouping differs**: Indian `1,24,500`; most Western `124,500`; some locales use spaces or dots as separators, and commas as decimal points. Use `Intl`, never manual string manipulation.
5. **Dates are formatted per locale with an unambiguous month**, and with a timezone where cutoffs matter. Never `03/04/2026`.
6. **Never concatenate translated strings.** Use interpolation with named placeholders and support plural rules (`Intl.PluralRules`), which differ by language.
7. **Allow 30–40% text expansion** (German, Finnish) and contraction (Chinese, Japanese). Fixed-width buttons and labels break first.
8. **RTL support** (Arabic, Hebrew, Urdu, Farsi) means mirroring the layout, not just the text: navigation, icons with direction, progress, and back gestures. **Numbers and currency amounts stay left-to-right** inside RTL text — get this wrong and amounts become unreadable.
9. **Translate error messages and status labels** — a localized app with English "PROCESSING" badges is a half-done job.
10. **Do not translate**: reference ids, IFSC/IBAN/SWIFT codes, currency codes, or bank names.
11. **Locale is a user preference**, not just a device setting; let users choose, and persist it. Currency display preference may differ from language.
12. **Test with the longest translation** and with a pseudo-locale before shipping.

## Timezone
- Store and transmit UTC; display in the user's timezone.
- **Show the timezone** on anything with a cutoff: settlement cycles, statement periods, limit resets, deadlines.
- Business-day calculations depend on a jurisdiction's holiday calendar — obtain it, do not invent it.
- "Today" is ambiguous across timezones; for financial records, prefer an explicit date plus the timezone.

## Number and amount input
- Accept the locale's decimal separator on input (`1.234,56` in de-DE) and normalize before submitting.
- Never submit a formatted string to the API; submit the raw exact value. -> `inputs.md`
- Numeric keypads must expose the correct decimal separator for the locale.

## Common mistakes
- `'₹' + amount.toFixed(2)` — wrong for every non-INR currency and wrong for Indian grouping.
- Western grouping applied to INR amounts in an Indian product.
- JPY shown with two decimals.
- String concatenation for messages, producing broken grammar in other languages.
- Fixed-width buttons that clip German labels.
- RTL layout with the amount mirrored, so `-₹1,250.00` renders unreadably.
- Status badges left untranslated.
- Statement period shown without a timezone, so users near midnight see the "wrong" transactions.
- Locale taken from the device only, ignoring the user's explicit preference.
- Translating a reference id or a bank code.

## Review checklist
- [ ] `Intl` used for currency, number and date formatting
- [ ] Decimal places driven by the currency; grouping by the locale
- [ ] No hardcoded symbols; multi-currency display correct
- [ ] Interpolation with plural rules; no concatenated strings
- [ ] Layout tolerant of 40% text expansion
- [ ] RTL mirrors layout while keeping numbers LTR
- [ ] Status labels and error messages localized; codes and ids not
- [ ] Timezone shown wherever a cutoff matters
- [ ] Locale-aware input parsing; raw values submitted
