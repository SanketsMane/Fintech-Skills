# End-to-End Testing

## Purpose
Prove that a complete money journey works across UI, API, database, provider and asynchronous processing — the way a real customer experiences it.

## Principles
- E2E tests are expensive and slow; spend them on journeys where failure costs money or trust.
- Assert the **financial outcome**, not just the screen. A green success page with no ledger entry is a failure.
- Flaky E2E tests get ignored, and ignored tests are worse than no tests.

## The journeys worth testing
1. Sign up → KYC → first deposit → balance reflects correctly
2. Send money / pay → confirmation → balance and ledger correct on both sides
3. Withdraw / payout → pending state → webhook/settlement → final state
4. Payment failure → clear error → **no** balance change
5. Refund → original preserved, refund visible, balances correct
6. Duplicate submit (double-tap) → exactly one transaction
7. Session expiry mid-flow → safe recovery, no partial money movement
8. Login → step-up auth on a payout → rejection without step-up

## Rules

1. **Every E2E money test asserts the database**: transaction row, status, ledger entries, balances — not only UI text.
2. **Drive the asynchronous parts explicitly**: trigger the webhook, run the job, wait for the queue — with deterministic waits, not `sleep`.
3. **Stub external providers** with a controllable mock so success, failure, timeout and delayed webhook are all reproducible.
4. **Deterministic data**: fresh accounts per run, seeded balances, fixed amounts, injected clock where cycles matter.
5. **Test the failure journeys**, not just success — the failure UX is where trust is lost.
6. **Never run against production** or with production credentials.
7. **Keep the suite small and fast enough to run on every PR**; move long journeys to a nightly run.
8. **Retries are for infrastructure flakiness only.** A test that fails intermittently on business logic is reporting a real race — investigate, do not retry.

## Implementation sketch

```ts
test('withdrawal completes and balances are correct', async ({ page, api, db, psp }) => {
  const user = await api.seedUser({ availableMinor: 500_00n, kycTier: 2 });
  await loginAs(page, user);

  await page.goto('/wallet/withdraw');
  await page.getByLabel('Amount').fill('200.00');
  await page.getByRole('button', { name: 'Continue' }).click();

  // review step must show fee and net before confirmation
  await expect(page.getByTestId('fee')).toHaveText('₹5.00');
  await expect(page.getByTestId('net')).toHaveText('₹195.00');
  await page.getByRole('button', { name: 'Confirm withdrawal' }).click();

  // UI must show processing, never success, before the provider confirms
  await expect(page.getByTestId('status')).toHaveText(/processing/i);

  const payout = await db.lastPayoutFor(user.id);
  expect(payout.status).toBe('PROCESSING');
  expect(await db.wallet(user.id)).toMatchObject({ availableMinor: 300_00n, heldMinor: 200_00n });

  await psp.sendWebhook('payout.succeeded', { reference: payout.id, amount: 20000, status: 'succeeded' });
  await expect.poll(() => db.payoutStatus(payout.id)).toBe('SUCCEEDED');

  expect(await db.wallet(user.id)).toMatchObject({ availableMinor: 300_00n, heldMinor: 0n });
  await expectLedgerBalanced(payout.id);
  await page.reload();
  await expect(page.getByTestId('status')).toHaveText(/completed/i);
});

test('double submit creates exactly one withdrawal', async ({ page, db, user }) => {
  await page.getByRole('button', { name: 'Confirm withdrawal' }).dblclick();
  await expect.poll(() => db.countPayoutsFor(user.id)).toBe(1);
});
```

## Async determinism
- Poll with a bounded timeout on a **state predicate**, never a fixed sleep.
- Expose a test-only endpoint or direct DB access to trigger jobs synchronously.
- Make the webhook mock deliver on demand so ordering can be controlled (including out-of-order delivery).

## Mobile E2E
Detox (React Native), Espresso (Android), XCUITest (iOS), Maestro (cross-platform). Additional cases that matter:
- App backgrounded mid-payment, then resumed.
- Network lost after submit, restored later — no duplicate transaction.
- Deep link into a transaction detail from a push notification.
- Biometric prompt cancelled.
-> `../../fintech-platform-uiux/references/mobile.md`

## Common mistakes
- Asserting only that a success page rendered.
- `await page.waitForTimeout(3000)` everywhere, producing slow and still-flaky tests.
- Shared test accounts, so parallel runs interfere.
- Running against a live sandbox with rate limits, causing random failures.
- Retrying a failing test until it passes, hiding a genuine race.
- Testing only the success path, so a broken error screen ships.
- No assertion that the UI shows processing rather than success while the payout is pending.

## Review checklist
- [ ] Critical money journeys covered, including failure journeys
- [ ] Financial state asserted in the database, not just the UI
- [ ] Async steps driven deterministically with polling predicates
- [ ] Providers mocked with controllable outcomes and webhook timing
- [ ] Fresh, deterministic data per run
- [ ] Double-submit and session-expiry journeys included
- [ ] No production access; no live credentials
- [ ] Suite stable — no retry masking of real races
