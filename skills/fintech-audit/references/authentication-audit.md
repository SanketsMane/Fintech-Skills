# Authentication Audit

## Purpose
Verify that identity is established securely and that credentials cannot be brute-forced, replayed, enumerated or stolen.

## What to check

### Credential storage
```bash
grep -rniE "bcrypt|argon2|scrypt|pbkdf2|md5|sha1|sha256|createHash" src/
```
- Modern KDF (Argon2id/scrypt/bcrypt cost ≥12)? Plain hash or reversible encryption is CRITICAL.
- Constant-time comparison for passwords, tokens, OTPs and signatures?

### Login flow
- Generic error messages for unknown user vs wrong password? Timing normalized?
- Rate limiting per account **and** per IP, in a shared store (not in-process)?
- Account lockout policy: does it exist, and can it be used to lock out other users (a DoS)?
- Are failed attempts logged and alertable?

### OTP
```bash
grep -rniE "otp|one.?time|verification.?code" src/
```
Check every one:
- Generated with a CSPRNG (not `Math.random()`)? — `Math.random()` for an OTP is CRITICAL.
- 6+ digits, single use, expiry ≤10 minutes?
- Verification attempt cap that invalidates the code?
- Send limits per phone/user/IP, with backoff?
- Returned in an API response anywhere? Logged anywhere? Both are CRITICAL.
- Constant-time comparison?

### Tokens and sessions
-> `../../fintech-engineer/references/session-security.md` for the correct patterns.
- JWT: algorithm allowlisted, `alg: none` rejected, `iss`/`aud`/`exp` verified, key rotation supported?
- Access-token lifetime; refresh-token rotation and reuse detection?
- Server-side revocation possible? Are sessions revoked on password change, MFA change, freeze?
- Session id regenerated on login (fixation)?
- Tokens in `localStorage`? In URLs? In logs?

### MFA and step-up
- Is MFA enforced **server-side** for money movement and security changes, or only in the UI?
- Is there a step-up requirement for payouts, new beneficiaries and 2FA changes?
- Can MFA be disabled without re-authentication or notification?

### Password reset
- Token entropy, hashed at rest, single-use, short-lived?
- Invalidated on use and on password change?
- All sessions revoked after a reset?
- Enumeration-resistant response?

### Enumeration
Check registration, login, reset, OTP send and "check if email exists" endpoints for differing responses, status codes or timing.

## Evidence gathering
```bash
grep -rniE "Math\.random\(\)" src/ | grep -iE "otp|token|code|reference|id"
grep -rniE "jwt\.(sign|verify)|jsonwebtoken|jose" src/ -A 5 | grep -iE "algorithm|secret|expiresIn"
grep -rniE "===\s*(otp|token|code)|==\s*(otp|token|code)" src/      # non-constant-time comparison
grep -rniE "rateLimit|throttle|limiter" src/ | head -30
grep -rniE "user not found|no account|email not registered|incorrect password" src/
```

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| `Math.random()` for OTP/reset tokens | CRITICAL |
| OTP returned in an API response | CRITICAL |
| Passwords stored plain/reversible/MD5 | CRITICAL |
| JWT accepts `alg: none` or algorithm switching | CRITICAL |
| MFA enforced only in the UI | CRITICAL |
| No OTP attempt cap (brute-forceable 6-digit code) | HIGH |
| No rate limiting on login or OTP send | HIGH |
| No session revocation on password change | HIGH |
| Reset token reusable or long-lived | HIGH |
| User enumeration on login/reset | MEDIUM–HIGH |
| Long-lived access tokens with no revocation | HIGH |
| In-process rate limiter behind multiple instances | HIGH |

## Rules
1. Test the enforcement point, not the UI. An MFA screen means nothing if the API accepts the request without it.
2. Check that rate limiting uses a shared store — an in-memory limiter across N pods multiplies the limit by N.
3. Verify OTP behaviour end to end: generation, storage, expiry, attempts, reuse after success.
4. Look for the second login path (admin login, mobile login, partner login) — it usually has weaker controls.
5. Do not assume a framework's defaults; read the configuration.

## Common mistakes
- Auditing the main login and missing the admin or partner login.
- Reporting "no rate limiting" without checking gateway or middleware configuration.
- Missing that the OTP is logged in a debug statement.
- Assuming `bcrypt.compare` is used correctly — check the awaited result is actually evaluated.
- Not checking whether sessions survive a password reset.

## Checklist
- [ ] Modern password hashing with adequate parameters
- [ ] CSPRNG for all codes and tokens; constant-time comparisons
- [ ] OTP: expiry, single use, attempt cap, send limits, never logged or returned
- [ ] Rate limiting present, shared across instances, on all auth endpoints
- [ ] JWT validation complete; algorithm allowlisted
- [ ] Session revocation on credential/MFA changes; rotation with reuse detection
- [ ] MFA/step-up enforced server-side for money and security actions
- [ ] Reset tokens hashed, single-use, short-lived, session-revoking
- [ ] No user enumeration in responses or timing
- [ ] All authentication entry points audited, not just the primary one
