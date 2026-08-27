# Money Handling

## Purpose
Represent, calculate and round monetary amounts so that the result is exact, reproducible, and identical in every part of the system.

## Principles
- **Money is not a number; it is an amount + a currency.** Carry both together everywhere.
- Floating point cannot represent 0.1. It has no place in financial arithmetic.
- Rounding is a business decision with a beneficiary. Make it explicit and apply it exactly once.
- Every calculation must be reproducible from stored inputs. Store the inputs, not just the result.

## Rules

1. **Never use `float`/`double`/JS `number` for money.** Not in the DB, not in the API, not in the model, not "temporarily" in a calculation.
2. **Choose one representation project-wide:**
   - *Integer minor units* (paise/cents) in `BIGINT` — best for currencies with fixed exponents, simple and fast.
   - *Exact decimal* — `NUMERIC(precision, scale)` / `DECIMAL`, `BigDecimal`, `decimal.Decimal`, `Prisma.Decimal`, `decimal.js`. Required when sub-minor precision matters (FX, interest, per-unit pricing).
3. **Never mix representations.** If the project uses minor units, a new service does not get to use decimals.
4. **Currency travels with the amount.** ISO 4217 code stored per amount or guaranteed by the account. Reject arithmetic across differing currencies at the type level.
5. **JSON transports money as a string or an integer minor unit — never a JSON number** if any consumer parses to double. Document it in the API contract.
6. **Rounding happens once, at a defined step, with a defined mode**, and the result is stored. Downstream code never re-rounds.
7. **Division and percentages need an explicit remainder policy.** The remainder must go somewhere named.
8. **Store the inputs of every derived amount**: rate, base, percentage, rounding mode, and the version of the rule applied.
9. **Never round to "clean up" a discrepancy.** A mismatch is a bug to investigate.
10. **FX conversion stores the rate, its source, its timestamp, and both amounts.** Never re-derive a historical conversion from a current rate.

## Representation reference

| Currency | Exponent | 1 unit = |
| --- | --- | --- |
| INR, USD, EUR, GBP | 2 | 100 minor units |
| JPY, KRW | 0 | 1 |
| KWD, BHD, JOD, TND | 3 | 1000 |

Do not hardcode "×100". Look up the exponent per currency, or store minor units with the currency and let a shared helper format.

## Implementation guidance

### Schema
```sql
-- Option A: minor units (recommended for fixed-exponent currencies)
amount_minor   BIGINT      NOT NULL CHECK (amount_minor >= 0),
currency       CHAR(3)     NOT NULL,

-- Option B: exact decimal
amount         NUMERIC(20, 4) NOT NULL CHECK (amount >= 0),
currency       CHAR(3)        NOT NULL,
```
Give scale headroom over the display precision (4 for 2-decimal currencies) so intermediate results are not silently truncated — but still round explicitly before storing a final amount.

Beware the driver: many MySQL/Postgres drivers return `DECIMAL` as a JS `number` or a string. Configure the driver to return strings and parse into a decimal type. A correct schema with a lossy driver is still float money.

### A money value object
```ts
export class Money {
  private constructor(readonly minor: bigint, readonly currency: string) {}
  static of(minor: bigint | number | string, currency: string) {
    return new Money(BigInt(minor), currency.toUpperCase());
  }
  private same(o: Money) {
    if (o.currency !== this.currency) throw new CurrencyMismatch(this.currency, o.currency);
  }
  plus(o: Money)  { this.same(o); return new Money(this.minor + o.minor, this.currency); }
  minus(o: Money) { this.same(o); return new Money(this.minor - o.minor, this.currency); }
  isNegative()    { return this.minor < 0n; }
}
```
Java: `BigDecimal` with an explicit `MathContext`; never `new BigDecimal(double)` — always `BigDecimal.valueOf` or the string constructor. Python: `decimal.Decimal("10.05")`, never `Decimal(10.05)`.

### Percentages without loss
```ts
// 2.5% fee on 1000.00 (100000 minor). Multiply first, divide last, round once.
const feeMinor = roundHalfEven(base.minor * 25n, 1000n);  // 25/1000 = 2.5%
```
Multiplying before dividing keeps precision. Doing `base * 0.025` in floating point does not.

### Splitting an amount N ways
```ts
function split(totalMinor: bigint, parts: number): bigint[] {
  const base = totalMinor / BigInt(parts);
  const remainder = Number(totalMinor % BigInt(parts));
  return Array.from({ length: parts }, (_, i) =>
    base + (i < remainder ? 1n : 0n));   // remainder distributed deterministically
}
```
The sum of the parts must equal the total exactly. Assert it in a test.

### Rounding modes
- `HALF_UP` — common commercial default.
- `HALF_EVEN` (banker's) — reduces systematic bias over many operations; common in accounting.
- `FLOOR`/`CEILING` — use when the beneficiary must be fixed (e.g. always round fees in the customer's favour).

Pick per calculation type, document it next to the formula, and test the `.005` boundary.

## Common mistakes
- `parseFloat(amount)` anywhere on a money path.
- `amount * 100` to convert to minor units on a float, producing 1999.9999999999998.
- Summing in JS `number` "because the values are small".
- Rounding at display time *and* at storage time, producing two different truths.
- Applying a fee percentage to an already-rounded value, then rounding again.
- Comparing money with `==` on floats, or with tolerance (`Math.abs(a-b) < 0.01`) — that tolerance is a hidden loss.
- Storing FX-converted amounts without the rate, making the historical figure unexplainable.
- Currency implied by the user's country rather than stored on the record.

## Review checklist
- [ ] No float/double/number anywhere on the money path, including serialization
- [ ] Single project-wide representation, matching the existing schema
- [ ] DB column type and driver mapping both verified as exact
- [ ] Currency present on every amount; cross-currency arithmetic impossible
- [ ] Rounding mode and step explicit, applied once, documented
- [ ] Division/percentage remainder policy defined and tested
- [ ] Split functions assert sum == total
- [ ] FX stores rate, source, timestamp and both amounts
- [ ] Boundary tests: 0, 1 minor unit, .005, largest realistic value, negative rejection
