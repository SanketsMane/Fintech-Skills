# Integration Testing

## Purpose
Prove that the parts that unit tests cannot cover — SQL, transactions, constraints, locking, concurrency, provider clients and webhooks — actually behave correctly together.

**This is the highest-value test layer in a fintech system.** Most money bugs live exactly here.

## Rules

1. **Use a real database of the same engine and major version as production.** SQLite standing in for Postgres tests nothing about locking, isolation or constraints.
2. **Run migrations to build the schema**, so constraints and indexes under test are the real ones.
3. **Isolate tests** with a transaction rollback per test, or a truncate-and-seed per test. Never share mutable state between tests.
4. **Stub providers at the HTTP boundary** (WireMock, MSW, nock, Testcontainers mock server) so serialization, headers, timeouts and status mapping are exercised.
5. **Test the transaction boundary**: force a failure after the first write and assert nothing persisted.
6. **Test concurrency for real** with parallel requests against the real database.
7. **Test constraint enforcement**: attempt the invalid write and assert the database rejects it.
8. **Test the webhook path end to end**: signature, dedupe, ordering, amount mismatch, unknown entity.
9. **Assert database state, not just responses** — balances, ledger entries, audit rows, idempotency records.
10. **No live provider credentials, ever.** Sandbox only, and only in a dedicated suite that is not part of the default run.

## Patterns

### Concurrency
```ts
it('does not overdraw under parallel withdrawals', async () => {
  const wallet = await seedWallet({ availableMinor: 100_00n });
  const attempts = Array.from({ length: 10 }, (_, i) =>
    request(app).post('/v1/withdrawals')
      .set('Idempotency-Key', `key-${i}`)          // distinct keys: these are 10 real attempts
      .send({ amount_minor: 100_00, currency: 'INR' }).auth(user));
  const results = await Promise.allSettled(attempts);
  const ok = results.filter(r => r.status === 'fulfilled' && r.value.status === 201);
  expect(ok).toHaveLength(1);

  const w = await getWallet(wallet.id);
  expect(w.availableMinor).toBe(0n);
  await expectLedgerBalances(wallet.id);            // derived ledger == stored balance
});
```

### Idempotency
```ts
it('returns the original result for a replayed key', async () => {
  const key = ulid();
  const first  = await post('/v1/payouts', body, { 'Idempotency-Key': key });
  const second = await post('/v1/payouts', body, { 'Idempotency-Key': key });
  expect(second.status).toBe(first.status);
  expect(second.body.id).toBe(first.body.id);
  expect(await countPayouts()).toBe(1);
  expect(await countLedgerEntriesFor(first.body.id)).toBe(2);
});

it('rejects a reused key with a different body', async () => {
  const key = ulid();
  await post('/v1/payouts', { ...body, amount_minor: 100 }, { 'Idempotency-Key': key });
  const res = await post('/v1/payouts', { ...body, amount_minor: 999999 }, { 'Idempotency-Key': key });
  expect(res.status).toBe(409);
  expect(await sumPayouts()).toBe(100n);
});
```

### Provider timeout → unknown, not failure
```ts
it('marks the payout unknown on timeout and keeps funds held', async () => {
  psp.onPost('/payouts').delayConnection(35_000);     // exceeds our read timeout
  const res = await post('/v1/payouts', body, { 'Idempotency-Key': ulid() });
  expect(res.status).toBe(504);
  const p = await getPayout(res.body?.id ?? lastPayoutId());
  expect(p.status).toBe('UNKNOWN');
  const w = await getWallet(walletId);
  expect(w.heldMinor).toBe(body.amount_minor);        // funds still held, not released
  expect(w.availableMinor).toBe(startingAvailable - BigInt(body.amount_minor));
});
```

### Transaction rollback
```ts
it('writes nothing when ledger posting fails', async () => {
  jest.spyOn(ledgerRepo, 'post').mockRejectedValueOnce(new Error('boom'));
  await expect(service.withdraw(input)).rejects.toThrow();
  expect(await getWallet(walletId)).toMatchObject({ availableMinor: startingAvailable });
  expect(await countLedgerEntries(walletId)).toBe(0);
  expect(await countPayouts()).toBe(0);
});
```

### Constraint enforcement
```ts
it('database rejects a negative balance regardless of application logic', async () => {
  await expect(db.execute(
    `UPDATE wallets SET available_minor = -1 WHERE id = $1`, [walletId]))
    .rejects.toThrow(/ck_wallet_non_negative|check constraint/i);
});
```

### Webhook
```ts
it.each([
  ['invalid signature', { sig: 'bad' },            401, 0],
  ['stale timestamp',   { ts: nowSec() - 600 },    400, 0],
  ['duplicate event',   { repeat: true },          200, 1],   // one effect only
  ['amount mismatch',   { amount: 999999 },        200, 0],   // accepted, not processed, flagged
])('%s', async (_n, opts, expectedStatus, expectedCredits) => { /* ... */ });
```

## Environment
```yaml
# docker-compose.test.yml
services:
  db:    { image: postgres:16, environment: { POSTGRES_PASSWORD: test }, tmpfs: [/var/lib/postgresql/data] }
  redis: { image: redis:7 }
```
Run migrations before the suite; use `tmpfs` for speed; keep the schema identical to production.

## Common mistakes
- SQLite in tests, Postgres in production — different locking, different constraint behaviour, different types.
- Mocking the repository, so the SQL is never executed.
- Asserting the HTTP response only.
- Concurrency "tests" with a mocked database that cannot contend.
- Shared seed data mutated by tests, causing order dependence.
- Provider stubbed by mocking your own client class.
- Real sandbox calls in the default test run, making CI flaky and slow.
- No test that forces a mid-transaction failure.

## Review checklist
- [ ] Real DB engine and version, schema built by migrations
- [ ] Per-test isolation
- [ ] Providers stubbed at HTTP level, including timeout simulation
- [ ] Concurrency and idempotency proven with parallel requests
- [ ] Rollback verified by forcing a failure
- [ ] Constraints tested directly against the database
- [ ] Webhook signature/dedupe/ordering/mismatch covered
- [ ] Database state asserted (balances, ledger, audit, idempotency)
- [ ] No live credentials in the suite
