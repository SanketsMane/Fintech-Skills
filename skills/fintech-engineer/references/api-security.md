# API Security

## Purpose
Harden the HTTP surface of a financial system against the attacks that actually get used against it.

## Principles
- Every request is hostile until authenticated **and** authorized for the specific object.
- The client is not part of your security perimeter — mobile apps are decompiled, web apps are edited in devtools.
- Defence in depth: gateway, framework, application, database. Assume any single layer is misconfigured.

## Rules

1. **HTTPS only**, HSTS enabled, no mixed content, TLS 1.2+ with modern ciphers. Reject plaintext at the edge.
2. **Authenticate before parsing anything expensive**, and authorize per resource. -> `authentication.md`, `authorization.md`
3. **Reject unknown fields** on state-changing endpoints; bind explicitly to a DTO. Mass assignment is how `role: "admin"` and `balance: 999999` get set.
4. **Rate limit every endpoint**, with stricter limits on auth, OTP, payment and payout. -> `rate-limiting.md`
5. **CORS is an allowlist of exact origins.** Never `*` with credentials, never reflect the `Origin` header, never allow `null`.
6. **Security headers**: `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`, `Content-Security-Policy`, `Referrer-Policy: strict-origin-when-cross-origin`, `X-Frame-Options: DENY` / `frame-ancestors 'none'`, `Permissions-Policy`.
7. **Cap request size and complexity**: body size, array lengths, string lengths, upload size, JSON depth, GraphQL depth/complexity, page size.
8. **No internal detail in responses**: no stack traces, no SQL, no provider payloads, no framework banners, no `X-Powered-By`.
9. **CSRF protection** wherever cookie-based auth is used: `SameSite=Lax|Strict`, plus a token for state-changing requests. Bearer-token APIs are not automatically safe if a cookie fallback exists.
10. **SSRF defence** on any endpoint that fetches a URL (webhook registration, avatar import, callback testing): allowlist schemes and hosts, resolve DNS and block private/link-local ranges, disable redirects, set timeouts. -> `injection-prevention.md`
11. **Uploads**: validate type by content not extension, cap size, store outside the web root or in object storage, generate new filenames, never execute, scan where required. -> `kyc.md`
12. **Admin and internal endpoints are separately authenticated and network-restricted**, never merely "unlisted".

## Mass assignment — the fintech version
```ts
// WRONG - one request sets role, balance, kycStatus
await User.update(req.body, { where: { id: req.user.id } });

// RIGHT - explicit allowlist, server-controlled fields never accepted
const dto = pick(req.body, ['firstName', 'lastName', 'addressLine1', 'city']);
await User.update(dto, { where: { id: req.user.id } });
```
Never allow the client to supply: `id`, `role`, `permissions`, `balance`, `status`, `kycStatus`, `createdAt`, `userId`/`tenantId`, `fee`, `commission`, or any amount that the server should compute.

**Amounts the server can compute, the server must compute.** Client-supplied `price`, `fee`, `total` or `cashback` on a checkout endpoint is a direct money-theft vector: recompute from the server's own data and reject mismatches.

## Enumeration and information leakage
- Uniform responses for "not found" vs "not yours" on financial resources.
- Uniform timing and messaging on login and OTP verification.
- No sequential ids in URLs, exports or webhooks.
- Error messages never differ based on whether an account exists.

## Headers and cookies for financial sessions
```
Set-Cookie: session=<opaque>; HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=1800
```
No tokens in `localStorage` for high-value sessions; no tokens in URLs (they land in logs, referrers and browser history).

## Gateway vs application
A WAF or API gateway is useful, not sufficient. Rate limits, authentication and authorization must also hold when a request reaches the service directly — internal networks get compromised, and staging routes get exposed.

## Common mistakes
- `cors({ origin: true, credentials: true })` — reflects any origin.
- Validating with a schema that has `additionalProperties` allowed by default.
- Trusting `X-Forwarded-For` for rate limiting without a trusted-proxy configuration — attackers set it freely.
- Debug/actuator/GraphQL-playground endpoints reachable in production.
- Verbose error middleware left enabled outside development.
- Authorization implemented in one middleware but bypassed by a route registered before it.
- Accepting `userId` from the body instead of the authenticated principal.
- Assuming the mobile app's certificate pinning prevents API abuse.

## Review checklist
- [ ] TLS enforced; security headers present
- [ ] Every route authenticated unless deliberately public, and the public list reviewed
- [ ] Per-resource authorization, not just role checks
- [ ] Explicit DTO binding; unknown fields rejected
- [ ] Server recomputes every amount it can
- [ ] CORS is an exact allowlist; credentials handled correctly
- [ ] Rate limits on auth, OTP, payment, payout, export
- [ ] Payload/complexity limits set
- [ ] No stack traces, SQL or provider payloads in responses
- [ ] SSRF and upload controls where applicable
- [ ] Admin surface separately protected
- [ ] Debug endpoints disabled in production
