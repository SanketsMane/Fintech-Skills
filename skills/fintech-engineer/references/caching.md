# Caching

## Purpose
Use caching to make a financial system fast without ever making it wrong.

## The rule that overrides everything
**Never make a money decision from a cache.** Balances, limits, permissions, KYC status, fraud state and prices used to authorize a transaction must be read authoritatively — inside the transaction that acts on them.

Caching a balance for *display* is fine, with an "as of" indicator. Caching a balance for *authorization* is a double-spend vector.

## Rules

1. **Classify every cached item**: display-only, decision-input, or reference data. Decision-input caching for money is prohibited.
2. **Never cache**: authorization decisions, balances used for spending, limit counters, session validity for sensitive actions, OTPs, KYC status used for gating, or anything user-specific in a shared cache without a key namespace.
3. **Key by everything that varies**, including user/tenant and currency. A missing tenant in a cache key is a cross-tenant data leak.
4. **Invalidate on write**, in the same flow as the write — preferably after commit, so a rolled-back transaction does not leave the cache purged incorrectly (or, better, write-through with the transaction outcome).
5. **Short TTLs for anything user-facing and financial**; long TTLs only for genuinely static reference data (currency exponents, country lists, fee schedules with version keys).
6. **Version or namespace the cache** so a deploy that changes the shape of a cached object cannot serve stale structures.
7. **Cache failures must not fail the request** for reads (fall through to the source) but must not silently serve stale data for anything financial either.
8. **Stampede protection**: single-flight/locking or probabilistic early expiry so an expiry does not send 5,000 concurrent requests to the database.
9. **Never cache in a way that survives a permission change**: revoking access must take effect immediately.
10. **Sensitive data in a shared cache must be encrypted or, preferably, not cached at all.** Redis is frequently under-secured. -> `pii-protection.md`

## What is safe to cache in a fintech system

| Item | Cacheable | Notes |
| --- | --- | --- |
| Currency metadata, country lists | Yes | Long TTL |
| Fee schedule *by version key* | Yes | Immutable per version |
| FX rate for display | Yes, short TTL | Never for executing a conversion without re-read |
| User profile (non-financial) | Yes, short TTL | Invalidate on update |
| Balance for display | Yes, very short TTL | Must show "as of"; never authorizes |
| **Balance for spending** | **No** | Read in the transaction |
| **Limit counters** | **No** | Atomic DB counters |
| **Permissions / roles** | **No** (or seconds, with immediate invalidation on change) | Revocation must be instant |
| **KYC tier for gating** | **No** | Read authoritatively |
| Transaction list page 1 | Yes, seconds | Invalidate on new transaction |
| Static content, assets | Yes | CDN |

## Implementation guidance

```ts
// display-only balance with explicit staleness
async function getDisplayBalance(walletId: string) {
  const key = `v2:wallet:${walletId}:display`;
  const hit = await redis.get(key);
  if (hit) return { ...JSON.parse(hit), stale: true };
  const fresh = await walletRepo.read(walletId);
  await redis.set(key, JSON.stringify({ ...fresh, asOf: new Date().toISOString() }), 'EX', 5);
  return { ...fresh, stale: false };
}

// spending path - no cache anywhere near it
await db.transaction(async tx => {
  const r = await tx.execute(
    `UPDATE wallets SET available_minor = available_minor - $1
      WHERE id = $2 AND available_minor >= $1`, [amountMinor, walletId]);
  if (r.rowCount !== 1) throw new InsufficientFunds();
  await postLedgerEntries(tx, ...);
});
await redis.del(`v2:wallet:${walletId}:display`);      // invalidate after commit
```

Single-flight to prevent stampedes:
```ts
const inflight = new Map<string, Promise<unknown>>();
function singleFlight<T>(key: string, fn: () => Promise<T>): Promise<T> {
  if (!inflight.has(key)) inflight.set(key, fn().finally(() => inflight.delete(key)));
  return inflight.get(key) as Promise<T>;
}
```

## Common mistakes
- Caching the balance and checking it before a debit — the double-spend classic.
- Caching a permission check for 5 minutes, so a frozen account keeps transacting.
- Cache key missing the tenant or currency, serving one customer another's data.
- Invalidating before commit, so a rollback leaves the cache repopulated with the uncommitted value by a concurrent read.
- Caching a whole user object including PII in a shared Redis with no auth.
- No TTL, so a stale value lives until the next deploy.
- Cache used as a database (idempotency records, holds) with eviction enabled.
- Serving a cached error response.
- Cache warming that reads from a replica with lag.

## Review checklist
- [ ] No cached value participates in a money or authorization decision
- [ ] Cache keys include user/tenant/currency and a version namespace
- [ ] Invalidation happens after commit, on every write path including jobs and admin
- [ ] TTLs appropriate; nothing financial cached long
- [ ] Stampede protection on hot keys
- [ ] Cache unavailability degrades to the source, not to stale-forever
- [ ] No PII or secrets in a shared cache
- [ ] Permission/status changes take effect immediately
