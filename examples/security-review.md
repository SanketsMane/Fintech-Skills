# Example — Security Review of a Change

A focused security review of a pull request, rather than a full audit.

**PR:** "Add support agent tools — view user details, issue refunds, adjust balances."

---

## The prompt

```
Review this PR for security issues before I merge. It adds support agent tooling.
```

Support tooling on a fintech platform is a high-risk surface: elevated privilege, access to customer data, and the ability to move money.

---

## Step 1 — Frame the review

```
Risk class: CRITICAL — this introduces a privileged actor who can move money
and read customer PII.

The questions that matter:
  1. Who exactly can access these endpoints, and how is that enforced?
  2. What can a support agent do, and is there a limit on it?
  3. Is every action logged with an actor and a reason?
  4. What customer data is exposed, and is it masked?
  5. Can an agent act on any user, or only assigned ones?
  6. Is there separation of duties for money movement?
```

## Step 2 — Findings

### [CRITICAL] Balance adjustment has no limit, no reason and no approval

```ts
// admin/support.controller.ts:88
@Post('/users/:userId/adjust-balance')
@Roles('SUPPORT')
async adjustBalance(@Param('userId') userId: string, @Body() body: { amountMinor: number }) {
  return this.walletService.adjust(userId, BigInt(body.amountMinor));
}
```

**Problem** Any support agent can credit any user any amount. No maximum, no reason code, no approver, no audit record, and `adjust()` writes the balance directly without ledger entries.

**Impact** A compromised or malicious support account can create unlimited money. Nothing detects it — there is no reconciliation between balance and ledger, so the drift is invisible.

**Fix**
1. Ledger entries in the same transaction (`DR adjustment_expense / CR user_wallet`).
2. Mandatory `reason_code` and free-text `notes` plus a ticket reference.
3. Per-agent per-day limit, enforced atomically.
4. Maker-checker above a threshold: `approved_by` required and `approved_by != requested_by`.
5. Audit record with actor, target, before/after, reason, correlation id.
6. Alert on adjustments above a threshold and on unusual volume per agent.

**Test** Agent A creates an adjustment above the threshold; assert it is not applied until a different agent approves; assert ledger entries exist; assert the audit row is written in the same transaction.

---

### [CRITICAL] Refund endpoint does not bound the refund to the original payment

```ts
// admin/support.controller.ts:112
const refund = await this.paymentService.refund(paymentId, BigInt(body.amountMinor));
```
`refund()` does not compare the requested amount against `amount_minor - refunded_minor`.

**Impact** An agent can refund more than was paid, repeatedly. Two concurrent refunds can also exceed the original even if a check existed in application code.

**Fix** Atomic guarded update plus a database constraint:
```sql
UPDATE payments SET refunded_minor = refunded_minor + $1
 WHERE id = $2 AND status = 'SUCCEEDED' AND refunded_minor + $1 <= amount_minor;
ALTER TABLE payments ADD CONSTRAINT ck_refund_bound
  CHECK (refunded_minor >= 0 AND refunded_minor <= amount_minor);
```

---

### [HIGH] Support can access any user; no scoping, no access log

```ts
@Get('/users/:userId')
@Roles('SUPPORT')
async getUser(@Param('userId') userId: string) { return this.userService.findFull(userId); }
```
`findFull` returns the full record including the unmasked bank account number, date of birth and government id.

**Fix** Return a masked projection by default; require a distinct permission and a reason for unmasked access; log every access with actor, target and purpose; consider scoping to users with an open ticket assigned to that agent.

---

### [HIGH] `SUPPORT` role checked, ownership never checked, no rate limit

The `@Roles('SUPPORT')` decorator is the only control. There is no per-agent rate limit, so a compromised account can enumerate and export the entire customer base at speed.

**Fix** Rate limits per agent on customer-data endpoints; alert on bulk access patterns.

---

### [MEDIUM] Impersonation is invisible to the user

Agents can act "as" a user, and the resulting transactions record the user as the actor.

**Fix** Store `on_behalf_of` on every audit record and transaction; surface "an agent performed this action" in the user's activity history; time-box impersonation sessions.

---

### [MEDIUM] `amountMinor` accepted as a JSON number

`{ amountMinor: number }` — large values lose precision as doubles, and the DTO does not reject negatives.

**Fix** Accept a string or a bounded integer, validate positivity and range, parse to an exact type.

---

## Step 3 — Summary for the author

```
Do not merge as-is. Three issues allow unauthorized money creation or movement:

CRITICAL
  1. adjust-balance: unlimited, unlogged, no ledger entries          (support.controller.ts:88)
  2. refund: not bounded against the original payment                (support.controller.ts:112)

HIGH
  3. Unmasked PII returned to any support agent, no access logging   (support.controller.ts:96)
  4. No rate limiting on customer-data endpoints

MEDIUM
  5. Impersonation not attributed or surfaced to the user
  6. Money amount accepted as a JSON number

The pattern behind 1 and 2 is the same: privileged endpoints were written without
the constraints the customer-facing equivalents already have. Worth checking whether
other admin endpoints share it.
```

---

## The review pattern to reuse

For any change that adds privilege:
1. **Who** can call it — role is not enough; check scope and assignment.
2. **What** they can do — is there a limit, and is it enforced atomically?
3. **Why** — is a reason captured?
4. **Who approves** — separation of duties above a threshold?
5. **Is it logged** — actor, target, before/after, reason, in the same transaction?
6. **What data is exposed** — masked by default?
7. **Is it detectable** — alerts on volume and value?
8. **Does the money path follow all the normal rules** — ledger, idempotency, constraints?

Admin and support surfaces routinely skip the controls the customer-facing equivalents have. That gap is where insider and account-takeover losses come from.
