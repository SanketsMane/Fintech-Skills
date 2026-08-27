# Code Review

## Purpose
Review a fintech change so that the defects which cost money are caught before merge — and so the review itself is useful rather than cosmetic.

## Principles
- Review for **correctness, security and failure behaviour** first. Style is last and mostly automatable.
- The diff is not the change. Read what the changed code calls and what calls it.
- A question is better than an assertion when you are unsure: "what happens if this runs twice?" beats "this is wrong".

## Review by risk class
| Class | Depth |
| --- | --- |
| LOW | Read the diff. Check it does what it says. |
| MEDIUM | Diff + callers + tests. Check contracts and error handling. |
| HIGH | Full flow trace, failure matrix, authorization, test adequacy. |
| CRITICAL | Everything above + concurrency reasoning + idempotency + ledger impact + migration and rollback. Two reviewers. |

## The questions to ask on every money-touching diff

**Money**
- Are amounts exact types? Any float anywhere in the path, including serialization?
- Is the currency explicit? Can two currencies meet?
- Where does rounding happen, in what mode, and does it happen more than once?

**Atomicity and concurrency**
- What must be atomic here? Is it in one transaction?
- Is there any network call inside the transaction?
- What happens if two of these run at the same time on the same wallet? Trace the interleaving.
- Is every conditional update checking its affected row count?

**Idempotency**
- What happens if this runs twice? What enforces that it cannot?
- Is the uniqueness at the database level or only in application logic?

**Authorization**
- Where does the subject come from — the token or the request?
- Is the object scoped to the principal in the query?
- Is there an equivalent admin/job path that bypasses this check?

**Failure**
- What happens on provider timeout? Is the outcome guessed?
- What happens if the DB write fails after the provider call succeeds?
- Are errors typed, and is retryability correct?

**Data**
- Do the constraints enforce the new invariant, or only the code?
- Is the migration expand/contract, reversible and safe with the old version running?

**Observability**
- Is there an audit record? Is it in the same transaction?
- Are logs structured, correlated, and free of secrets and PII?

**Tests**
- Is there a test for duplicate execution and for concurrency?
- Are money assertions exact?
- Was the suite actually run?

## What to block a merge for
- Float money, or an exact type lost in serialization
- Read-modify-write on a balance without a guard
- Missing idempotency on a money-moving endpoint
- Missing per-resource authorization
- External call inside a transaction
- Timeout treated as a definite failure
- Ledger entries missing for a balance change
- Secrets or PII in logs
- Irreversible migration on financial data
- Deleted or skipped tests
- "Tests pass" claimed without evidence

## What not to block for
Formatting, naming preferences, alternative-but-equivalent structure, speculative abstractions, or performance concerns without a measurement. Raise them as non-blocking comments or leave them out.

## Review comment quality
```
Bad:  "This is wrong."
Good: "If two withdrawals arrive concurrently, both can pass this balance check
       (line 42) before either writes (line 51). Suggest the atomic form:
       UPDATE ... WHERE available_minor >= $amount, then check rowCount.
       Blocking - CRITICAL path."

Bad:  "Add a test."
Good: "Please add an integration test that fires this endpoint twice with the
       same Idempotency-Key concurrently and asserts a single payout row plus
       two ledger entries. Blocking."
```
Say whether a comment is blocking. Give the reason and the safer pattern.

## Self-review before requesting review
Run through the same list on your own diff. Then state, in the PR description: risk class, what changed, failure modes considered, tests run and their results, migration and rollback plan, and anything labelled `ASSUMED` or `UNKNOWN`.

## Common mistakes
- Approving because CI is green.
- Reviewing only the added lines and missing that a check was removed.
- Nitpicking style on a CRITICAL diff while missing the missing lock.
- Rubber-stamping a "small" one-line change to a balance calculation.
- Not asking where the money goes when a new credit path appears.
- Accepting "we'll add tests later" on a money path.

## Review checklist
- [ ] Risk class agreed
- [ ] Money types, currency and rounding verified
- [ ] Atomicity, locking and concurrency reasoned through explicitly
- [ ] Idempotency enforced at the database level
- [ ] Authorization scoped per resource on every path, including admin and jobs
- [ ] Failure and timeout handling correct; no guessed outcomes
- [ ] Ledger and audit records present and transactional
- [ ] Constraints and migration safety confirmed
- [ ] Tests adequate for the risk class and demonstrably executed
- [ ] Blocking vs non-blocking clearly marked in comments
