# Refactoring

## Purpose
Improve financial code without changing its behaviour — and know when not to.

## Principles
- **Refactoring changes structure, not behaviour.** If the numbers change, it is not a refactor; it is a functional change and needs the full process.
- In fintech, an unnecessary rewrite is a risk with no upside. Existing ugly code that produces correct numbers has value that a clean rewrite does not yet have.
- Characterization tests come first. You cannot preserve behaviour you have not captured.

## When to refactor
- The current structure is actively blocking a required change.
- The same financial formula exists in more than one place (real risk of drift).
- A money path has no seam for testing.
- The code is genuinely unsafe: no constraints, no idempotency, read-modify-write balances.
- Repeated incidents trace to the same structural weakness.

## When *not* to refactor
- "It's not how I would have written it."
- To introduce a preferred framework, ORM, or pattern.
- Immediately before a release.
- While fixing an unrelated bug (separate the commits).
- As a side effect of a feature request that did not ask for it.
- Across a module you have not fully understood.

**Default: propose, do not perform.** Suggest the refactor, state the benefit and the risk, and let the user decide.

## The safe sequence

```
1. CAPTURE   Write characterization tests that pin current behaviour exactly,
             including the wrong-looking bits. Golden values for all money math.
2. VERIFY    Run them. They must pass against the current code, unchanged.
3. CHANGE    Refactor in small steps, running the tests after each.
4. COMPARE   For financial calculations, run old and new side by side over real
             historical inputs and assert identical outputs.
5. SHIP      Behind a flag if the path is CRITICAL; compare in production before
             removing the old path.
```

Step 4 is not optional for anything computing money. A shadow-run over a month of historical transactions catches what unit tests miss.

## Characterization test example
```ts
// Pin what the system does today - bugs included. Fix them separately, deliberately.
const HISTORICAL: Array<[Input, Output]> = loadFixtures('fee-cases-2025.json');
test.each(HISTORICAL)('legacy fee behaviour preserved', (input, expected) => {
  expect(computeFee(input)).toEqual(expected);
});
```
If you discover a bug while capturing, do not silently fix it inside the refactor. Record it, raise it, and fix it as its own change with its own test — otherwise the numbers change and nobody knows why.

## Safe refactorings on money code
- Extract a duplicated formula into one shared function (highest value).
- Introduce a `Money` type where primitives were used, without changing values.
- Add a repository seam so a service can be tested.
- Replace read-modify-write with an atomic conditional update — **this changes behaviour under concurrency (correctly)**, so treat it as a fix, not a refactor, and test it as one.
- Split a 400-line service method into named steps with the same transaction boundary.
- Add constraints matching invariants the code already enforces — verify no existing row violates them first.

## Risky refactorings requiring extra care
- Changing the transaction boundary (can silently break atomicity).
- Replacing an ORM or query builder on a money path.
- Changing serialization of amounts (precision loss risk).
- Merging two similar-but-not-identical calculation paths — they usually differ for a reason nobody documented.
- Renaming database columns or status values.

## Incremental migration (strangler pattern)
For genuinely unsafe legacy money code:
1. Put the new implementation behind a flag.
2. Run both, compare outputs, log divergence — do not act on the new one yet.
3. Once divergence is zero over a meaningful volume and period, switch reads.
4. Keep the old path available for rollback for a full cycle.
5. Remove the old path only after a settlement/reconciliation cycle has passed cleanly.

## Common mistakes
- Refactoring and fixing a bug in one commit, so the diff is unreviewable.
- No characterization tests, so "no behaviour change" is an assertion, not a fact.
- Rewriting a settlement calculation because it looked convoluted, and changing rounding by accident.
- Merging two fee paths that differed for a legitimate legacy reason.
- Big-bang replacement of a payment integration with no shadow period.
- Refactoring code you have not traced end to end.
- Doing it unasked, on a CRITICAL path, in a PR that was supposed to add a field.

## Review checklist
- [ ] The change is genuinely behaviour-preserving (or is labelled as a fix, not a refactor)
- [ ] Characterization/golden tests written and passing before the change
- [ ] Financial outputs compared over historical data
- [ ] Transaction boundaries unchanged or deliberately reviewed
- [ ] Small, reviewable commits; refactor separated from fixes
- [ ] Flag/shadow strategy for CRITICAL paths
- [ ] Scope agreed with the user before starting
