# Authorization

## Purpose
Decide whether *this* principal may perform *this* action on *this* specific object. Broken authorization is the most common and most expensive vulnerability class in fintech applications.

## Principles
- **Authentication ≠ authorization.** A valid token says who you are, nothing more.
- **Role checks are not ownership checks.** "Is a merchant" does not mean "owns this payout".
- Authorization is enforced on the server, on every request, for every object touched — including nested ones.
- Deny by default. A new endpoint should be inaccessible until explicitly permitted.

## Rules

1. **Never take the subject from the request.** `userId`, `merchantId`, `tenantId`, `accountId` come from the authenticated principal, never from the body, query or a header the client controls.
2. **Every object load is scoped**: `WHERE id = :id AND user_id = :principal` — not "load then compare", and definitely not "load and trust".
3. **Check at the data layer, not just the route.** A repository that can return any row will eventually be called from an unguarded path.
4. **Nested and related objects are checked too**: a transaction belongs to a wallet which belongs to a user; verify the whole chain, not just the leaf.
5. **Bulk and list endpoints filter by principal** — never "fetch all, filter in the client".
6. **Admin actions require an explicit permission**, are logged with actor and reason, and never accept an arbitrary target without a scope check.
7. **Multi-tenant systems scope every query by tenant**, ideally enforced structurally (row-level security, a mandatory query filter, or a per-tenant connection) rather than by developer discipline.
8. **Field-level authorization** where needed: who may see a full bank account number, a PAN, an internal note, another user's KYC document.
9. **Re-check on state change.** Permissions can be revoked mid-session; long-lived tokens must not authorize a payout after an account is frozen.
10. **404 rather than 403** for objects the caller may not know exist — applied consistently.

## The IDOR test
For every endpoint that accepts an identifier, ask: *what happens if I substitute another user's id?* Then actually write that test.

```ts
it('cannot read another user\'s transaction', async () => {
  const other = await createTransactionFor(userB);
  const res = await api.get(`/v1/transactions/${other.id}`).auth(userA);
  expect(res.status).toBe(404);              // not 200, not 403 with details
});
```
Do this for: transactions, wallets, payouts, beneficiaries, KYC documents, statements, invoices, tickets, exports, and every admin endpoint.

## Patterns

### Scoped repository
```ts
class TransactionRepo {
  // No unscoped finder is exposed at all.
  findForActor(id: string, actor: Principal) {
    return db.one(
      `SELECT * FROM transactions
        WHERE id = $1 AND (user_id = $2 OR $3 = TRUE)`,
      [id, actor.userId, actor.isAdminWithPermission('txn.read.any')]);
  }
}
```

### Policy objects (works in any language)
```ts
const payoutPolicy = {
  view:    (a: Principal, p: Payout) => p.userId === a.userId || a.can('payout.read.any'),
  create:  (a: Principal)            => a.can('payout.create') && a.kycTier >= 2 && !a.frozen,
  approve: (a: Principal, p: Payout) => a.can('payout.approve') && p.createdBy !== a.userId, // no self-approval
  cancel:  (a: Principal, p: Payout) => p.status === 'PENDING' && (p.userId === a.userId || a.can('payout.cancel.any')),
};
```
Centralize policies; do not scatter `if (user.role === 'admin')` through controllers.

### Separation of duties
For money-releasing actions above a threshold: maker ≠ checker. The creator of a payout cannot approve it. Enforce in code, not in process documentation.

### Postgres row-level security (strong tenant isolation)
```sql
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON transactions
  USING (tenant_id = current_setting('app.tenant_id')::uuid);
```
Set `app.tenant_id` per connection/transaction from the authenticated principal. A missed `WHERE` clause then fails closed.

## Common mistakes
- `GET /api/transactions?userId=123` trusting the query parameter.
- Route-level `requireRole('merchant')` with no ownership check inside.
- `findById(id)` then rendering, with the ownership check only in the UI.
- GraphQL: root resolver authorized, nested `user { bankAccounts { number } }` not.
- Admin endpoints protected by an obscure path or a shared static token.
- Authorization based on a JWT claim that was true when the token was issued.
- Export/report endpoints returning cross-tenant rows because the filter was applied after aggregation.
- A "support" role able to trigger refunds or credits with no limit, no reason field and no log.
- Mass-assignable `userId` letting a caller create a record owned by someone else.

## Review checklist
- [ ] Principal derived only from the authenticated session
- [ ] Every object fetch scoped in the query
- [ ] Nested relations authorized, including GraphQL resolvers
- [ ] List/export endpoints filtered by principal/tenant
- [ ] Policies centralized and deny-by-default
- [ ] Admin permissions explicit, logged, reason-captured, and rate limited
- [ ] Separation of duties on releasing money above threshold
- [ ] Revocation/freeze respected mid-session
- [ ] IDOR tests exist for every id-accepting endpoint
- [ ] Tenant isolation enforced structurally where multi-tenant
