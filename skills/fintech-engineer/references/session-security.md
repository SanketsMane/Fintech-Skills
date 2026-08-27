# Session Security

## Purpose
Keep an authenticated session bound to the right person, for the right duration, revocable at any moment.

## Principles
- A session is a standing grant to move money. Treat its lifetime and storage accordingly.
- Revocation must be immediate and total — that is impossible with stateless tokens alone, so design for it.
- Anything the client stores can be stolen; anything in a URL will be logged.

## Rules

1. **Opaque server-side sessions** (cookie → session store) are the safest default for web financial apps. Choose JWTs only when you need statelessness, and then add a revocation mechanism.
2. **Cookies**: `HttpOnly; Secure; SameSite=Lax` (or `Strict` for admin), scoped `Path`, no `Domain` wildcard wider than needed.
3. **Never store high-value tokens in `localStorage`/`sessionStorage`** — any XSS exfiltrates them silently.
4. **Regenerate the session id on login and on privilege change** (session fixation).
5. **Idle timeout 15–30 min for consumer finance, 5–15 min for admin; absolute timeout regardless of activity** (8–12 h).
6. **Access token short (5–15 min); refresh token rotating and single-use** with reuse detection: if an old refresh token is presented, revoke the whole family and alert.
7. **Server-side revocation list or session table** so logout, password change, freeze, or fraud response kills access immediately.
8. **Revoke all sessions on**: password change, MFA change, email/phone change, suspected compromise, account freeze, user request.
9. **Bind the session to context**: device id, and optionally a coarse fingerprint. A large context change should force re-authentication, not silently continue.
10. **Show active sessions/devices to the user** with the ability to terminate them.
11. **No tokens in URLs, query strings, referrers, or logs.**
12. **Mobile storage**: iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`), Android Keystore/EncryptedSharedPreferences. Never plain `UserDefaults`/`SharedPreferences`/AsyncStorage.

## JWT specifics
If you must use JWTs:
```
- Allowlist the algorithm server-side; reject `none` and reject algorithm switching (RS256 → HS256 with the public key as the HMAC secret).
- Verify `iss`, `aud`, `exp`, `nbf`, and `jti`.
- Keep them short-lived; put revocation on the refresh token and a deny-list on `jti` for emergencies.
- Do not put PII or balances in the payload — it is base64, not encrypted.
- Rotate signing keys; support two keys during rotation via `kid`.
- Re-read role/KYC/freeze state from the database for any L3 action instead of trusting stale claims.
```

## Refresh token rotation with reuse detection
```
1. Client presents refresh token R1 (hashed lookup in DB).
2. Server issues A2 + R2, marks R1 as used, links R2 -> family F.
3. If R1 is presented again (already used) -> the token was stolen or replayed:
      revoke every token in family F, force re-authentication, raise a security event.
```
Store only hashes of refresh tokens.

## Step-up and freshness
Track `auth_time` on the session. For L3 actions require `now - auth_time < 15 min` or a fresh MFA challenge. Record the step-up on the session so the user is not prompted repeatedly within the window — but never extend the window silently across a payout.

## Common mistakes
- JWT with a 30-day expiry and no revocation path — a stolen token is valid for a month.
- Logout that only clears the client-side store.
- Session id unchanged after login, enabling fixation.
- Refresh tokens stored in plaintext in the database.
- `SameSite=None` without a real cross-site need, opening CSRF.
- Sessions surviving a password reset.
- Admin sessions with the same lifetime as consumer sessions.
- Access token also used as the WebSocket auth and never expiring on that channel.
- Storing tokens in AsyncStorage in a React Native banking app.

## Review checklist
- [ ] Session storage and cookie flags correct
- [ ] Session id regenerated on login/privilege change
- [ ] Idle and absolute timeouts set, admin stricter
- [ ] Refresh rotation with reuse detection; hashes stored
- [ ] Immediate server-side revocation possible and wired to security events
- [ ] All sessions revoked on credential/MFA/contact changes
- [ ] Freshness enforced for money movement
- [ ] No tokens in URLs, logs, or web storage
- [ ] Mobile tokens in Keychain/Keystore
- [ ] Users can view and terminate sessions
