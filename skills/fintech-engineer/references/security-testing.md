# Security Testing

## Purpose
Actively try to break the system's trust boundaries before someone else does — as automated tests that run forever, not as a one-off review.

## Principles
- Every security control deserves a test that proves it fails closed.
- Authorization tests are the highest-value security tests in a fintech codebase, because IDOR is the most common serious finding.
- Automated tests catch regressions; they do not replace a manual review or a penetration test. Say so plainly rather than implying coverage you do not have.

## The test suites to build

### 1. Authorization matrix (highest priority)
For every endpoint that accepts an identifier, test every actor class:
```ts
const ACTORS = ['owner', 'otherUser', 'otherTenant', 'unauthenticated', 'supportRole', 'adminRole'] as const;
const EXPECT: Record<string, Record<typeof ACTORS[number], number>> = {
  'GET  /v1/transactions/:id': { owner: 200, otherUser: 404, otherTenant: 404, unauthenticated: 401, supportRole: 200, adminRole: 200 },
  'POST /v1/payouts':          { owner: 201, otherUser: 403, otherTenant: 403, unauthenticated: 401, supportRole: 403, adminRole: 403 },
  'POST /v1/admin/adjustments':{ owner: 403, otherUser: 403, otherTenant: 403, unauthenticated: 401, supportRole: 403, adminRole: 201 },
};
// generate a test per (endpoint, actor) pair - a missing entry fails the suite
```
This matrix is the single most effective security artefact you can add to a fintech codebase.

### 2. Authentication
- Expired token rejected; tampered signature rejected; `alg: none` rejected; algorithm-swap rejected.
- Token from a deleted/frozen user rejected.
- Session invalid after logout, after password change, after MFA change.
- Refresh token reuse revokes the family.
- OTP: attempt cap, expiry, single-use, no reuse after success.
- Login rate limit enforced; response identical for existing and non-existing accounts.

### 3. Input and injection
- SQL/NoSQL payloads in every string field (`' OR '1'='1`, `{"$ne": null}`).
- Path traversal in any file parameter (`../../etc/passwd`).
- SSRF payloads on any URL field (`http://169.254.169.254/`, `http://localhost:6379`).
- XSS payloads stored and then rendered in the admin console.
- Oversized payloads, deeply nested JSON, huge arrays.
- Unicode and null-byte tricks in identifiers.

### 4. Mass assignment
For every update endpoint, attempt to set `role`, `balance`, `status`, `kycStatus`, `userId`, `tenantId`, `fee`, `amount`, `createdAt` — assert none take effect.

### 5. Business-logic abuse
- Negative and zero amounts.
- Amount larger than balance; amount exceeding limits.
- Refund greater than the original; multiple refunds summing over the original.
- Reuse of an idempotency key with a different body.
- Replay of a captured webhook request.
- Concurrent requests to bypass a limit (this is a security test as much as a concurrency test).
- Client-supplied `fee`/`total`/`cashback` overriding server calculation.

### 6. Rate limiting
Assert 429 after the configured threshold on login, OTP, payment and export — and that the counter is shared across instances.

### 7. Secrets and disclosure
- Error responses contain no stack trace, SQL, or provider payload.
- Log sample contains no secrets or PII (assert with a scanner over test-run logs).
- No secrets in the repo (CI secret scanning).
- Debug endpoints unreachable in production configuration.

## Implementation guidance

```ts
describe('IDOR - transactions', () => {
  it.each(['GET /v1/transactions/:id', 'GET /v1/transactions/:id/receipt'])
  ('%s is not accessible cross-user', async (route) => {
    const victim = await seedTransactionFor(userB);
    const res = await callAs(userA, route.replace(':id', victim.id));
    expect(res.status).toBe(404);
    expect(JSON.stringify(res.body)).not.toContain(String(victim.amountMinor));
  });
});

describe('mass assignment', () => {
  it('ignores privileged fields on profile update', async () => {
    await callAs(userA, 'PATCH /v1/me', { firstName: 'A', role: 'ADMIN', balance: 999999, kycTier: 3 });
    const u = await db.user(userA.id);
    expect(u.role).toBe('USER'); expect(u.kycTier).toBe(1);
    expect((await db.wallet(userA.id)).availableMinor).toBe(0n);
  });
});
```

## Automated tooling (supplementary)
SAST on every PR, dependency scanning with a build-failing policy for critical CVEs, secret scanning, container image scanning, and DAST against a staging environment. -> `dependency-security.md`

These tools find categories; the tests above find the bugs that actually cost money.

## Common mistakes
- Testing authorization for one endpoint and assuming the pattern holds.
- Testing only "unauthenticated is rejected", never "another authenticated user is rejected".
- Security tests in a separate suite that is skipped in CI.
- Asserting a 403 while the response body still contains the resource.
- Scanning dependencies but never failing the build.
- Assuming a WAF makes application tests unnecessary.
- Presenting automated scan results as a security assessment.

## Review checklist
- [ ] Authorization matrix covering every id-accepting endpoint and every actor class
- [ ] Authentication lifecycle tests including revocation and token tampering
- [ ] Injection payloads across all input surfaces, including SSRF and traversal
- [ ] Mass-assignment attempts on every update endpoint
- [ ] Business-logic abuse cases (negatives, over-refund, limit bypass, replay)
- [ ] Rate limiting asserted and shared across instances
- [ ] Disclosure checks on errors and logs
- [ ] Security suite runs in CI on every PR and fails the build
