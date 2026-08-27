# Rate Limiting

## Purpose
Bound how often an actor can invoke an operation, to stop brute force, enumeration, cost attacks (SMS/provider fees), scraping and accidental client retry storms.

## Principles
- Rate limiting is a security control, not just a capacity control.
- Limit by the most meaningful identity available: user > API key > device > IP. IP alone is weak (NAT, mobile carriers, rotating proxies).
- Different endpoints deserve wildly different limits. One global limit is close to useless.
- The limit must live where it cannot be bypassed — shared store, not per-process memory.

## Rules

1. **Distributed counter store** (Redis or equivalent) so limits hold across instances. In-memory limits fail the moment you scale out.
2. **Layer limits**: per user + per IP + per device + global. An attacker who rotates IPs still hits the per-user limit; a distributed attack still hits the global one.
3. **Endpoint-specific budgets** — suggested starting points, tune with real traffic:

| Endpoint | Limit |
| --- | --- |
| Login | 5 / 15 min per account, 20 / 15 min per IP |
| OTP send | 3 / hour per phone, 5 / day per user, hard cap per IP |
| OTP verify | 5 attempts per OTP, then invalidate |
| Password reset request | 3 / hour per account |
| Payment create | 10 / min per user |
| Payout create | 5 / min, plus a daily count limit |
| Beneficiary add | 5 / day per user |
| Balance/read APIs | 60–120 / min per user |
| Statement/export | 5 / hour per user |
| Public/unauthenticated | strict, and consider a challenge |
| Admin actions | logged, limited, alert on volume |

4. **Return `429` with `Retry-After`** and rate-limit headers so well-behaved clients back off instead of hammering.
5. **Never leak information through limits**: the response for a rate-limited login must not reveal whether the account exists.
6. **Progressive penalties** for repeated violations: longer windows, temporary blocks, CAPTCHA/challenge, then manual review — rather than permanent hard lockout, which is self-inflicted DoS.
7. **Cost-bearing operations get their own budget** (SMS, KYC verification calls, penny-drop, provider API calls that are billed).
8. **Idempotency is not rate limiting**, and rate limiting is not idempotency. You need both. -> `idempotency.md`
9. **Trust the client IP only through a configured trusted-proxy chain.** Never read `X-Forwarded-For` blindly.
10. **Alert on limit breaches** at scale — a spike is a security signal. -> `monitoring.md`

## Algorithms
- **Fixed window** — simplest, allows a 2× burst at the boundary. Fine for coarse limits.
- **Sliding window (log or weighted)** — accurate, slightly more expensive. Good default for auth.
- **Token bucket** — allows controlled bursts, smooth refill. Best for API traffic.
- **Concurrency limit** — cap in-flight requests per user for expensive operations (exports, reports).

## Implementation guidance

```lua
-- Redis token bucket, atomic via Lua (avoids the check-then-set race)
local key, rate, burst, now, cost = KEYS[1], tonumber(ARGV[1]), tonumber(ARGV[2]), tonumber(ARGV[3]), tonumber(ARGV[4])
local b = redis.call('HMGET', key, 'tokens', 'ts')
local tokens = tonumber(b[1]) or burst
local ts     = tonumber(b[2]) or now
tokens = math.min(burst, tokens + (now - ts) * rate)
if tokens < cost then
  redis.call('HMSET', key, 'tokens', tokens, 'ts', now); redis.call('EXPIRE', key, 3600)
  return {0, tokens}
end
redis.call('HMSET', key, 'tokens', tokens - cost, 'ts', now); redis.call('EXPIRE', key, 3600)
return {1, tokens - cost}
```

Business-level limits are different from request-level limits and must be enforced transactionally:
```sql
-- daily payout count/value limit, atomic
UPDATE user_daily_limits
   SET used_count = used_count + 1, used_minor = used_minor + $1
 WHERE user_id = $2 AND day = $3
   AND used_count + 1 <= max_count AND used_minor + $1 <= max_minor;
```
-> `race-conditions.md`

## Fail-open vs fail-closed
If the rate-limit store is down:
- **Fail closed** for authentication, OTP and money movement — refuse rather than allow unlimited attempts.
- **Fail open** (with an alert) for read endpoints, to avoid a full outage.
Make the choice explicit per endpoint; the default in most libraries is fail-open.

## Common mistakes
- In-memory limiter behind a load balancer with 6 pods — effectively 6× the limit.
- Limiting by IP only, blocking an entire office or letting a botnet through.
- Rate limiting login but not OTP resend, enabling an SMS-cost attack.
- No cap on OTP verification attempts, so a 6-digit code is brute-forced.
- Global limit so high it never triggers.
- 429 without `Retry-After`, causing clients to retry immediately and amplify the problem.
- Applying limits at the gateway only, while internal routes bypass it.
- Rate limiting the API but leaving an unlimited GraphQL endpoint that batches 500 operations per request.

## Review checklist
- [ ] Shared, distributed counter store
- [ ] Per-user, per-IP, per-device and global layers
- [ ] Auth, OTP, payment, payout, export limits defined and tuned
- [ ] OTP attempt cap invalidates the code
- [ ] Business limits enforced atomically in the database
- [ ] 429 with Retry-After; no information leakage
- [ ] Trusted-proxy configuration correct
- [ ] Fail-open/closed decided per endpoint
- [ ] Breach alerting wired to monitoring
