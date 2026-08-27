# Testing Audit

## Purpose
Assess whether the test suite would actually catch the defects that cost money — not whether the coverage number is high.

## The rule
**Coverage percentage is close to meaningless here.** A codebase at 85% coverage with no concurrency test, no idempotency test and no authorization test is untested where it matters.

## What to check

### 1. Inventory
```bash
find . -path ./node_modules -prune -o -name "*.test.*" -print -o -name "*.spec.*" -print -o -path "*test*" -name "*.java" -print | head -50
grep -rniE "describe\(|it\(|test\(|@Test" --include=*test* . | wc -l
```
Where are tests, what frameworks, what runs in CI, and does CI **fail** on failures?

### 2. The critical-path matrix
For each money-moving operation, check whether a test exists for each case. Report the gaps as a table — this is the single most useful output of a testing audit.

| Case | Withdrawal | Payment | Refund | Webhook | Settlement |
| --- | --- | --- | --- | --- | --- |
| Happy path | ✓ | ✓ | ✓ | ✓ | ✓ |
| Invalid input | ✓ | ✓ | ✗ | ✗ | – |
| Unauthorized (other user) | **✗** | **✗** | **✗** | – | **✗** |
| Insufficient balance | ✓ | ✓ | – | – | – |
| Zero / negative amount | ✗ | ✗ | ✗ | – | – |
| Boundary / precision | **✗** | **✗** | **✗** | – | **✗** |
| Duplicate request (sequential) | ✗ | ✓ | ✗ | ✓ | ✗ |
| **Duplicate request (concurrent)** | **✗** | **✗** | **✗** | **✗** | **✗** |
| **Concurrency / parallel execution** | **✗** | **✗** | – | – | – |
| Provider timeout | **✗** | ✗ | ✗ | – | – |
| Provider failure | ✓ | ✓ | ✗ | – | – |
| Rollback on mid-transaction failure | **✗** | **✗** | **✗** | – | ✗ |
| Out-of-order webhook | – | – | – | **✗** | – |
| Amount mismatch webhook | – | – | – | **✗** | – |

Bold the ones that permit money loss.

### 3. Test quality, not just presence
- **Are integration tests run against a real database of the same engine?** SQLite standing in for Postgres tests nothing about locking or constraints. (HIGH finding.)
- **Are repositories mocked in "integration" tests?** Then the SQL is untested.
- **Are money assertions exact**, or tolerance-based (`toBeCloseTo`)? Tolerance on money is a finding.
- **Is the ledger asserted**, or only the balance?
- **Are providers stubbed at the HTTP boundary** or by mocking the internal client? The latter cannot catch serialization or status-mapping errors.
- **Is time injectable?** Cycle, expiry and window logic cannot be tested otherwise.
- **Are tests deterministic and order-independent?**
- **Is there a flaky-test suppression** (`.skip`, `xit`, `@Ignore`, retries) hiding a real race?
```bash
grep -rniE "\.skip\(|xit\(|xdescribe\(|@Ignore|@Disabled|test\.todo|retry\(" --include=*test* . | head -30
```

### 4. Security testing
- Is there an authorization matrix test? (Its absence is a HIGH finding for a fintech codebase.)
- Injection, mass assignment and rate-limit tests?
- Do security tests run in CI, or in a suite that is skipped?

### 5. CI enforcement
- Do tests run on every PR? Does a failure block the merge?
- Are lint and type checks enforced?
- Is there a coverage floor on the money modules specifically (more useful than a global floor)?
- Are migration tests run?

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| No concurrency test on the balance path | HIGH |
| No idempotency/duplicate test on money endpoints | HIGH |
| No authorization/IDOR tests | HIGH |
| Integration tests against a different database engine | HIGH |
| Repositories mocked, SQL never executed | HIGH |
| Money assertions with tolerance | MEDIUM–HIGH |
| Provider timeout untested | MEDIUM–HIGH |
| Skipped/ignored tests on money paths | MEDIUM–HIGH |
| Tests not blocking merge in CI | HIGH |
| No rollback test | MEDIUM |
| No boundary/precision tests | MEDIUM |
| Low coverage on non-critical code | LOW |

## Rules
1. Produce the gap matrix; it converts a vague "testing is weak" into an actionable list.
2. Read the tests, do not count them. A test that mocks everything asserts nothing.
3. Check whether the CI configuration actually fails the build.
4. Look for skipped tests — they usually mark a known, unfixed race.
5. Do not report a low coverage number as a finding on its own; report the specific untested dangerous case.

## Common mistakes
- Reporting the coverage percentage as the finding.
- Assuming "integration test" in the filename means a real database is used.
- Missing that the test suite is not wired to block merges.
- Not checking money assertion precision.
- Overlooking that provider stubs cannot simulate timeouts as configured.

## Checklist
- [ ] Test inventory and CI enforcement verified
- [ ] Critical-path gap matrix produced
- [ ] Real database used for transactional/concurrency tests
- [ ] Money assertions exact; ledger asserted
- [ ] Providers stubbed at the HTTP boundary, timeouts simulable
- [ ] Authorization/security tests present and running
- [ ] Time injectable; boundary cases covered
- [ ] Skipped/ignored tests identified and explained
- [ ] Findings name the specific untested dangerous case
