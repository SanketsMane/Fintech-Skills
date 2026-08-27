# Testing Strategy

## Purpose
Decide what to test, at what level, for a system where a missed case costs money. Testing in fintech is not about coverage percentages; it is about proving the dangerous cases are handled.

## Principles
- **Test the failure paths.** The happy path is the least likely place a financial bug hides.
- Coverage of money logic matters far more than coverage of controllers.
- A test that mocks the database cannot prove concurrency, constraints or transactions — the three things most likely to be wrong.
- **Never claim a change is tested if you did not execute the tests.**

## The fintech test pyramid

```
        E2E money journeys (few, high value)        -> e2e-testing.md
      Integration: DB, transactions, providers      -> integration-testing.md
   Unit: money math, rules, state machines, policies -> unit-testing.md
        Plus: security tests, concurrency tests, regression suite
```

Additional axes that a normal pyramid misses and fintech requires:
- **Concurrency tests** — parallel execution against a real database.
- **Idempotency tests** — the same request twice, sequentially and simultaneously.
- **Failure-injection tests** — provider timeout, DB failure mid-transaction, crash between steps.
- **Reconciliation tests** — feed a provider report with mismatches and assert correct classification.
- **Authorization tests** — cross-user and cross-tenant access attempts per endpoint.

## The mandatory case matrix
For any money-moving operation, these cases exist or the change is not done:

| # | Case | Assert |
| --- | --- | --- |
| 1 | Happy path | Balances, ledger, status, response all correct |
| 2 | Invalid input | Rejected, nothing written |
| 3 | Unauthenticated | 401, nothing written |
| 4 | Unauthorized (other user's resource) | 404/403, nothing written, nothing leaked |
| 5 | Insufficient balance | Rejected, no partial write |
| 6 | Zero / negative / non-numeric amount | Rejected |
| 7 | Boundary amounts (1 minor unit, max, limit ±1) | Correct on both sides |
| 8 | Precision (.005, .999, remainder splits) | Exact, rounding as specified |
| 9 | Duplicate request, sequential | Exactly one effect, same response |
| 10 | Duplicate request, concurrent | Exactly one effect |
| 11 | N concurrent different requests on one wallet | No overdraft, ledger balances |
| 12 | Provider timeout | State = unknown/reconcile, funds held, no guess |
| 13 | Provider business failure | Terminal failure, hold released, ledger consistent |
| 14 | Provider success + local write failure | Recoverable; reconciliation resolves |
| 15 | Webhook duplicate | One effect |
| 16 | Webhook out of order | Terminal state not regressed |
| 17 | Webhook with wrong amount | Not processed; flagged |
| 18 | Webhook with invalid signature | Rejected, logged |
| 19 | Expired session / OTP | Rejected |
| 20 | Limit exceeded (per txn, daily, KYC tier) | Rejected atomically |
| 21 | Frozen/suspended account | Rejected |
| 22 | Rollback | No partial state, no orphan ledger entries |

## Rules

1. **Every CRITICAL change gets cases 1–22** or an explicit, justified exclusion.
2. **Money assertions are exact.** No tolerance, no `toBeCloseTo`, no float comparison.
3. **Assert the ledger, not only the balance.** A correct balance with wrong entries is still a bug.
4. **Test against a real database** for anything involving transactions, constraints, locking or concurrency. Testcontainers, a Docker service, or a dedicated test schema.
5. **Providers are stubbed at the HTTP boundary**, not by mocking your own client — so serialization, timeouts and status mapping are exercised.
6. **Time is injectable.** Expiry, cycles and windows cannot be tested with the real clock.
7. **Tests must be deterministic and independent** — no shared mutable fixtures, no ordering dependence, no random amounts without a seed.
8. **Run the tests.** Report the command and the result. If they cannot run, say precisely what is unverified.

## Test data
- Use realistic amounts including awkward ones: 0.01, 33.33, 999999.99, values that do not divide evenly.
- Never use production data. Generate synthetic PII. -> `pii-protection.md`
- Seed system accounts (fee income, clearing, suspense) in fixtures, or ledger assertions will be meaningless.

## What to prioritize when time is short
1. Concurrency and idempotency on the balance path.
2. Authorization (cross-user/tenant) on every id-accepting endpoint.
3. Provider timeout / unknown outcome handling.
4. Money math boundaries and rounding.
5. Webhook duplicate and out-of-order.

Everything else can wait; these five are where the money goes missing.

## Common mistakes
- 90% coverage, all of it controllers and getters, none of it concurrency.
- Mocking the repository so the test passes while the SQL is wrong.
- Asserting only the HTTP response, never the database state.
- Tolerance-based money assertions hiding rounding bugs.
- Tests that share a database row and pass only in a specific order.
- Provider stubbed by mocking your own wrapper, so a change in their contract is invisible.
- Using `new Date()` inside tests for cycle boundaries.
- Committing tests that were never actually executed.

## Review checklist
- [ ] The 22-case matrix covered or exclusions justified
- [ ] Exact money assertions; ledger asserted alongside balance
- [ ] Real database used for transactional and concurrency tests
- [ ] Providers stubbed at the HTTP layer, including timeouts
- [ ] Time injectable; boundary/cycle cases tested
- [ ] Authorization tests for every id-accepting endpoint
- [ ] Tests deterministic and independent
- [ ] Tests actually executed; results reported honestly
