# Unit Testing

## Purpose
Prove that the pure financial logic — money arithmetic, fee and commission formulas, state machines, eligibility rules, policies — is exactly right, fast, and forever.

## What belongs in a unit test
Logic with no I/O: money value objects, rounding, splitting, fee/tax/commission calculation, limit evaluation, state-transition validation, authorization policy functions, formatting and parsing, risk scoring, and mapping of provider statuses.

If it needs a database, it is an integration test. -> `integration-testing.md`

## Rules

1. **Exact assertions on money.** Compare exact integers or decimal strings; never `toBeCloseTo`, never floats.
2. **Table-driven tests** for formulas — one case per interesting input, including every boundary.
3. **Test the boundaries deliberately**: 0, 1 minor unit, limit − 1, limit, limit + 1, the `.005` rounding case, the largest realistic value, and values that do not divide evenly.
4. **Assert invariants, not just outputs**: split parts sum to the total; debits equal credits; fee ≤ base; percentages never produce more than the pool.
5. **Every state-machine transition tested**, allowed and disallowed, including terminal-state immutability.
6. **Every policy function tested for allow and deny**, including the "different user", "different tenant", "revoked permission" cases.
7. **Property-based tests where they earn their place**: for splitting, rounding and conversion, assert `sum(parts) == total` and `round(round(x)) == round(x)` over generated inputs.
8. **No network, no database, no clock, no randomness** — inject all four.

## Implementation guidance

```ts
describe('computeFee', () => {
  const rule = { id: 'r1', version: 3, percentBps: 250, minMinor: 100n, maxMinor: 5000n,
                 rounding: 'HALF_EVEN' as const, basis: 'GROSS' as const };
  const cases: [bigint, bigint, string][] = [
    [0n,        100n,   'zero base still hits the minimum'],
    [1n,        100n,   'tiny base -> minimum'],
    [10_000n,   250n,   '2.5% of 100.00'],
    [10_050n,   251n,   'HALF_EVEN on .25 -> 251'],   // 10050*250/10000 = 251.25
    [1_000_000n, 5000n, 'cap applied'],
  ];
  test.each(cases)('base %s -> fee %s (%s)', (base, expected) => {
    expect(computeFee(base, rule).feeMinor).toBe(expected);
  });
});

describe('split', () => {
  it('always sums to the total', () => {
    fc.assert(fc.property(fc.bigInt(0n, 10n ** 12n), fc.integer(1, 50), (total, parts) => {
      const s = split(total, parts);
      expect(s.reduce((a, b) => a + b, 0n)).toBe(total);
      expect(Math.max(...s.map(Number)) - Math.min(...s.map(Number))).toBeLessThanOrEqual(1);
    }));
  });
});

describe('transaction state machine', () => {
  it('rejects any transition out of a terminal state', () => {
    for (const to of ALL_STATES) {
      expect(() => assertTransition('SUCCEEDED', to)).toThrow(InvalidTransition);
      expect(() => assertTransition('FAILED', to)).toThrow(InvalidTransition);
    }
  });
});
```

Java/Spring equivalent:
```java
@ParameterizedTest
@CsvSource({ "10000, 250", "10050, 251", "1000000, 5000" })
void computesFeeExactly(long baseMinor, long expectedMinor) {
  assertThat(feeCalculator.compute(BigDecimal.valueOf(baseMinor), RULE).movePointRight(0).longValueExact())
      .isEqualTo(expectedMinor);
}
```

## Injecting the uncontrollable
```ts
type Clock = { now(): Date };
const fixedClock: Clock = { now: () => new Date('2026-03-14T00:00:00Z') };
const seededRandom = mulberry32(42);
```
Cycle boundaries, expiry, holding periods and rate effective-dates all need a controllable clock.

## Common mistakes
- Testing that the function "returns a number" rather than the exact value.
- Only testing round numbers, missing every rounding bug.
- Mocking so heavily that the test asserts the mock's behaviour.
- Snapshot tests on money output — they lock in whatever was produced, including bugs.
- One giant test asserting fifteen things, so a failure says nothing about which rule broke.
- Testing the happy transition only, never the forbidden ones.
- Randomized inputs with no seed, producing flaky failures nobody can reproduce.
- Using `new Date()` so a test passes today and fails at a month boundary.

## Review checklist
- [ ] Exact money assertions with exact types
- [ ] Table-driven coverage of boundaries and rounding cases
- [ ] Invariants asserted (sums, balance, bounds)
- [ ] All state transitions, allowed and forbidden
- [ ] Policy allow/deny cases including cross-user
- [ ] Clock and randomness injected
- [ ] No I/O; fast and deterministic
- [ ] Failure messages identify the specific rule that broke
