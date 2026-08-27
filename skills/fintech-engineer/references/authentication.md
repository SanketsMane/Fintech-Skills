# Authentication

## Purpose
Establish *who* is making a request, with the assurance level a financial action requires.

## Principles
- Authentication proves identity; it never grants permission. -> `authorization.md`
- Different actions need different assurance: viewing a balance is not adding a beneficiary.
- Every authentication mechanism is also an abuse surface (OTP cost, account lockout, enumeration).
- Never build custom cryptography; use the platform's vetted primitives.

## Rules

1. **Passwords** (if used): hash with Argon2id (preferred), scrypt or bcrypt (cost ≥ 12). Never MD5/SHA-1/SHA-256-only, never a home-made salt scheme, never reversible encryption.
2. **Minimum length ≥ 12**, no composition gymnastics, check against a breached-password list, no forced rotation without cause.
3. **Constant-time comparison** for passwords, OTPs, tokens and signatures.
4. **Generic auth errors**: "Invalid credentials" — never "user not found" vs "wrong password". Normalize timing too.
5. **MFA required for money movement** and for changing security-relevant settings (password, email, phone, beneficiary, payout account, 2FA itself).
6. **Step-up authentication** for high-risk actions even inside a live session: re-enter password/biometric/OTP for payouts, new beneficiaries, and limit increases.
7. **OTP discipline**: 6+ digits from a CSPRNG, single use, 5-minute expiry, max 3–5 verification attempts then invalidate, per-user and per-phone send limits with backoff, never returned in the API response, never logged.
8. **Lockout with care**: progressive delays and rate limiting rather than permanent lockout (which becomes a denial-of-service against your own users). Alert on patterns.
9. **Enumeration resistance** on registration, login, password reset and OTP: identical responses and timing whether or not the account exists.
10. **Password reset tokens**: high-entropy, hashed at rest, single-use, short-lived, invalidated on use and on password change; all sessions revoked afterwards.
11. **Notify the user** out-of-band on: password change, MFA change, new device login, beneficiary added, payout account changed.
12. **Device binding** for mobile financial apps: bind the session/refresh token to a device identifier and re-authenticate on change.

## Assurance levels
Define them once and map every action:

| Level | Requirement | Typical actions |
| --- | --- | --- |
| L1 | Valid session | View dashboard, list transactions |
| L2 | Session + fresh auth (< 15 min) | Change profile, download statement |
| L3 | Session + MFA/step-up now | Send money, add beneficiary, payout, change 2FA |
| L4 | L3 + additional verification/cooling period | Increase limits, change registered phone/email, first payout to a new account |

Enforce the level server-side, per endpoint. A client that skips the step-up screen must still be rejected.

## Token-based auth
- Access tokens short-lived (5–15 min), refresh tokens long-lived, rotating, and revocable. -> `session-security.md`
- Validate `alg`, `iss`, `aud`, `exp`, `nbf` and the signature — with an allowlisted algorithm. Reject `none`.
- Never trust claims for authorization decisions that can go stale (role, KYC tier, balance) without revalidating against the database on sensitive actions.

## Third-party / social login
- Validate the ID token signature and audience server-side; never trust a client-supplied profile.
- Bind to a verified email/phone; do not auto-merge accounts on an unverified email.
- Decide explicitly whether a social account may perform L3 actions without an additional factor.

## Biometrics (mobile)
Biometric unlock is a *local* convenience over a stored credential, not a server-side authentication factor by itself. The server must still receive a token it can validate, and the token must be stored in the Keychain/Keystore with biometric protection.

## Common mistakes
- OTP returned in the response "for testing" and left in production.
- OTP valid indefinitely, or re-verifiable after success.
- Unlimited OTP resends — an SMS-cost attack and a brute-force enabler.
- Password reset token that does not expire or is not single-use.
- Sessions not revoked after a password change.
- Login endpoint without rate limiting because "the WAF handles it".
- `user.password === input` comparison, or `bcrypt.compare` result used with `!=` on a promise.
- Trusting a JWT's `role` claim for an admin action months after the role was revoked.
- MFA enforced in the UI but not in the API.

## Review checklist
- [ ] Modern password hashing with correct parameters
- [ ] Constant-time comparisons for all secrets
- [ ] Generic, timing-normalized auth errors
- [ ] MFA/step-up enforced server-side for L3+ actions
- [ ] OTP: entropy, expiry, single use, attempt cap, send limits, never logged
- [ ] Reset tokens hashed, single-use, short-lived, sessions revoked
- [ ] Enumeration resistance verified on all identity endpoints
- [ ] Rate limiting on every auth endpoint
- [ ] Security-event notifications to the user
- [ ] Token validation includes algorithm allowlist and audience checks
