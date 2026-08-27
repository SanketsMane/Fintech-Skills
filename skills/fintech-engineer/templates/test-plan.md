# Test Plan — <change name>

> Reference: `../references/testing-strategy.md`. Scale to the risk class.

**Risk class:** **Flow:** **Author:**

---

## Mandatory case matrix

| # | Case | Level | Test name / file | Status |
| --- | --- | --- | --- | --- |
| 1 | Happy path | integration | | |
| 2 | Invalid input rejected, nothing written | unit + integration | | |
| 3 | Unauthenticated → 401 | integration | | |
| 4 | Unauthorized (other user's resource) → 404/403, no leakage | integration | | |
| 5 | Insufficient balance | integration | | |
| 6 | Zero / negative / non-numeric amount | unit | | |
| 7 | Boundary amounts (1 minor unit, max, limit ±1) | unit | | |
| 8 | Precision / rounding (.005, remainders, splits) | unit | | |
| 9 | Duplicate request — sequential, same key | integration | | |
| 10 | Duplicate request — concurrent, same key | integration | | |
| 11 | N concurrent different requests on one wallet | integration | | |
| 12 | Provider timeout → UNKNOWN, funds held | integration | | |
| 13 | Provider business failure → terminal, hold released | integration | | |
| 14 | Provider success + local write failure → recoverable | integration | | |
| 15 | Webhook duplicate → one effect | integration | | |
| 16 | Webhook out of order → terminal state not regressed | integration | | |
| 17 | Webhook amount mismatch → not processed, flagged | integration | | |
| 18 | Webhook invalid signature → rejected, logged | integration | | |
| 19 | Expired session / OTP | integration | | |
| 20 | Limit exceeded (per txn, daily, KYC tier) | integration | | |
| 21 | Frozen / suspended account | integration | | |
| 22 | Rollback: no partial state, no orphan ledger entries | integration | | |

> Mark any excluded case with a reason. Do not leave blanks.

## Assertions required on every money test
- [ ] Exact balance values (no tolerance)
- [ ] Ledger entries present, balanced, correct accounts
- [ ] Transaction status correct
- [ ] Audit record written
- [ ] Idempotency record state correct
- [ ] Response body matches the stored state

## Environment
- Database: <engine + version, matching production>
- Provider stub: <tool; can it simulate timeouts?>
- Clock: <injectable?>
- Isolation: <transaction rollback / truncate per test>

## Regression
- Existing tests expected to fail: <list, with why each change is intentional>
- Golden/characterization tests for the affected calculations: <files>
- Contract tests protecting fields used by old clients: <files>

## Execution record
> Fill this in after running. Report honestly.

| Command | Result | Covers |
| --- | --- | --- |
| `npm test` | | |
| `npm run test:integration` | | |
| `npm run lint` / typecheck | | |
| `npm run test:e2e` | | |

**Not verified:** <what could not be run, and why>
