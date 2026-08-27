# Authentication UI

## Purpose
Get users into the product securely without making them feel interrogated, and put friction exactly where the risk is.

## Rules

1. **Friction matches risk.** Logging in to check a balance is not the same as authorizing a payout. -> `../../fintech-engineer/references/authentication.md`
2. **Never reveal whether an account exists.** Identical messaging and timing for unknown and known identifiers, on login, reset and OTP.
3. **Generic failure messages**: "Incorrect email or password." Never "no account found" or "wrong password".
4. **Show remaining attempts only when a lockout is imminent**, and explain the recovery path.
5. **OTP entry**: individual boxes or a single field with `autocomplete="one-time-code"`, numeric keyboard, auto-advance, paste support, auto-submit on completion, a visible countdown, and a resend that is disabled until it is genuinely available.
6. **Say where the code went**, masked: "Sent to •••••• 4321".
7. **Biometric prompt at the right moment** — on app open for re-entry, and again as step-up for money movement. Always offer a fallback (PIN/password).
8. **Step-up is explained**: "Confirm it's you to send ₹1,250.00". The user should understand the friction is protecting them.
9. **Session expiry is graceful**: warn before it happens, allow extension, and never lose entered form data on re-authentication.
10. **Password field**: show/hide toggle, strength feedback that is honest (length matters most), no arbitrary composition rules, and `autocomplete="current-password"` / `"new-password"` correctly set.
11. **Never auto-submit a login form** on paste or autofill without the user's action.
12. **Logout is obvious and immediate**, and confirms if there is unsaved work.

## Screens

**OTP**
```
      Enter the code
      We sent a 6-digit code to •••••• 4321

      ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐
      │2│ │4│ │8│ │ │ │ │ │ │
      └─┘ └─┘ └─┘ └─┘ └─┘ └─┘

      Resend code in 0:42
      Wrong number?  Change it
```
After the code expires, say so and offer resend rather than failing silently on submit.

**Step-up before a payout**
```
      Confirm it's you
      You're sending ₹1,250.00 to Priya Sharma.

      [ Use Face ID ]
      or enter your PIN
```
Show the amount and recipient in the step-up screen — this is a genuine second chance to catch an error.

**Session expiry**
```
      Your session is about to expire
      For your security, you'll be signed out in 2 minutes.
      [ Stay signed in ]   [ Sign out ]
```

## Error messages
| Situation | Message |
| --- | --- |
| Wrong credentials | "Incorrect email or password." |
| Too many attempts | "Too many attempts. Try again in 15 minutes, or reset your password." |
| OTP wrong | "That code isn't right. 2 attempts remaining." |
| OTP expired | "That code has expired. We can send you a new one." |
| Account locked | "Your account is temporarily locked for security. [Reset password] or contact support." |
| Account frozen | "Your account is on hold. Please contact support — reference SUP-2231." |

Never: "User not found", "Password incorrect for this account", "This email is not registered".

## Registration
- Ask for the minimum needed to create the account; collect the rest later, in context.
- Email/phone verification explained and immediate.
- Password requirements stated *before* the user types, not as errors after.
- Terms and privacy links visible, not buried; explicit consent where required.

## Common mistakes
- "No account with that email" — a free user-enumeration oracle.
- OTP field that does not accept paste, or clears on a single wrong digit.
- Resend enabled instantly, inviting SMS-cost abuse (and it will be abused).
- Biometric prompt on app open but no step-up before a payout.
- Session expiring mid-payment and discarding the entered details.
- Password rules revealed only through repeated rejection.
- Autofill triggering a submit before the user is ready.
- MFA enforced in the UI while the API accepts requests without it.
- OTP visible in a notification preview on the lock screen (set the notification flags appropriately).

## Review checklist
- [ ] No account enumeration in messages or timing
- [ ] OTP: paste, autofill, countdown, honest resend, expiry handling
- [ ] Masked destination shown for codes
- [ ] Step-up before money movement, showing amount and recipient
- [ ] Biometrics with a working fallback
- [ ] Session expiry warned, extendable, non-destructive
- [ ] Password requirements shown upfront; correct autocomplete attributes
- [ ] Lockout messaging includes a recovery path
- [ ] Server enforces everything the UI enforces
