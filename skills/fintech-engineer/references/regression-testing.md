# Regression Testing

## Purpose
Ensure that a change does not break behaviour that already worked — and that every bug fixed stays fixed.

## Principles
- **"Small change" is not a risk assessment.** In financial code the smallest diffs cause the largest incidents.
- Every production bug becomes a permanent test. That is how a suite earns its value.
- A failing test after a deliberate behaviour change is the system working; update it intentionally, never reflexively.

## Rules

1. **After any HIGH/CRITICAL change, enumerate the regression surface** in writing:
   - Existing tests that cover this code (which pass, which now fail, and why)
   - APIs whose behaviour or contract changed
   - Screens and mobile clients (including versions you cannot update)
   - Services and consumers of the affected events
   - Background jobs and scheduled work
   - Reports, exports, statements and reconciliation
   - Admin and support functionality
   - Third-party integrations and partner webhooks
2. **Never delete or skip a failing test to make a build pass.** Understand it first. If the behaviour changed intentionally, update the test and say so in the change description.
3. **Every bug fix ships with a test that fails before the fix and passes after.** Reference the incident/ticket in the test name.
4. **Golden/characterization tests for financial calculations**: pin the exact outputs of fee, commission, tax, interest and settlement computations across a representative input set. Any change to these outputs must be deliberate and reviewed.
5. **Contract tests for API compatibility**: assert the response shape and types that clients depend on, including the fields old mobile versions read.
6. **Data-shape regression**: when a migration changes storage, assert that historical rows still read correctly.
7. **Run the full suite before declaring completion**, not only the tests you wrote.

## Golden test pattern

```ts
// A change in any of these numbers is a business-visible change, not a refactor.
const GOLDEN: Array<[bigint, string, bigint, bigint, bigint]> = [
  // baseMinor, ruleVersion, expectedFee, expectedTax, expectedNet
  [100_00n, 'v3', 250n, 45n, 97_05n],
  [ 33_33n, 'v3',  83n, 15n, 32_35n],
  [999_99n, 'v3', 2500n, 450n, 972_49n],
];
test.each(GOLDEN)('settlement math is stable for %s', (base, v, fee, tax, net) => {
  const r = computeSettlementLine(base, ruleVersion(v));
  expect([r.feeMinor, r.taxMinor, r.netMinor]).toEqual([fee, tax, net]);
});
```
When a rule genuinely changes, add a **new** golden set for the new rule version and keep the old one — historical calculations must remain reproducible.

## Contract test pattern
```ts
it('payout response keeps fields required by app <= 3.4', async () => {
  const res = await post('/v1/payouts', body, headers);
  expect(res.body).toMatchObject({
    id: expect.any(String),
    status: expect.stringMatching(/^(PROCESSING|SUCCEEDED|FAILED)$/),
    amount_minor: expect.any(Number),
    currency: expect.any(String),
  });
  // old clients parse `net_minor`; removing it is a breaking change
  expect(res.body).toHaveProperty('net_minor');
});
```

## The regression report
Include this with any HIGH/CRITICAL change:

```
Regression surface
- Tests affected:      12 (3 updated intentionally: fee now excludes tax - see decision note)
- API changes:         payout response adds `fee_breakdown` (additive, safe)
- Clients affected:    web (updated), Android <= 3.2 ignores the new field (verified)
- Jobs affected:       settlement-daily (uses computeFee - golden tests updated for v4)
- Reports affected:    merchant statement (fee column now itemized)
- Integrations:        none
- Verified by:         `npm test` (412 passed), `npm run test:e2e` (18 passed)
- Not verified:        production data migration timing (staging only)
```

## Common mistakes
- Running only the new tests.
- Deleting a failing assertion because "the new behaviour is correct" without confirming it is.
- No test added for a fixed bug, so it returns in three months.
- Changing a fee formula and updating the golden values in the same commit with no explanation.
- Ignoring mobile clients that cannot be updated.
- Assuming an additive API field is always safe (it is not, for exhaustive parsers and strict schema validators).
- No characterization tests on financial calculations, so a "refactor" silently changes outputs.

## Review checklist
- [ ] Regression surface enumerated in writing
- [ ] Full suite run, not just new tests
- [ ] Every intentional test change explained
- [ ] Bug fix accompanied by a failing-then-passing test
- [ ] Golden values for financial calculations, versioned per rule change
- [ ] Contract tests protect fields used by clients you cannot update
- [ ] Jobs, reports, exports and integrations considered
- [ ] No test skipped or deleted to make the build green
