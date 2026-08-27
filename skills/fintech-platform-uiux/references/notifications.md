# Notifications

## Purpose
Tell users about money movement promptly and safely, without becoming noise they mute — which would then hide the alert that matters.

## Categories and defaults

| Category | Channel | Default |
| --- | --- | --- |
| Money received | Push + in-app | On |
| Money sent / debited | Push + in-app | On |
| Payment failed | Push + in-app + email | On, cannot be disabled |
| Payout completed / failed | Push + in-app + email | On |
| Security event (login, password, beneficiary, 2FA) | Push + email/SMS | **On, cannot be disabled** |
| Low balance | Push | User-configurable |
| KYC status change | Push + in-app | On |
| Settlement paid | Push + email | On |
| Statements ready | In-app + email | On |
| Marketing | Push/email | **Off by default**, explicit opt-in |

Security and failure notifications are not optional. Marketing must never be bundled with transactional consent.

## Rules

1. **Never put sensitive data in a push payload.** No full amounts on the lock screen if the user has opted for privacy, no account numbers, no OTP codes in a preview that other people can read.
2. **OTP notifications**: on Android use a category that does not show content on the lock screen when privacy is enabled; on iOS mark the notification appropriately. Better still, rely on OS autofill.
3. **Deep link to the exact record**, authenticated. A notification about a transaction opens that transaction, not the home screen. -> `navigation.md`
4. **Notification and in-app state must agree.** A push saying "payment completed" while the app shows "processing" destroys trust — both read from the same server state.
5. **Never notify before the state is terminal** for success. Notify on processing only when it is genuinely useful and clearly labelled.
6. **Batch and rate-limit.** Ten transactions in a minute should not be ten pushes; summarize.
7. **In-app notification centre** with read/unread state, grouped by day, and the same content as the pushes.
8. **Permission requested in context**, after the user has done something worth notifying about — never on first launch. -> `permission-states.md`
9. **Handle permission denial gracefully**: explain what they will miss and how to enable it later; keep in-app and email channels working.
10. **Quiet hours and preferences** the user controls, except for security and failure alerts.

## Push permission priming
```
  Get notified when money arrives
  We'll let you know about payments, transfers and anything
  that needs your attention. You can change this anytime.
  [ Turn on notifications ]     [ Not now ]
```
Ask after the first successful transaction, not at launch. A denied permission is expensive to recover.

## Content quality
```
Good:  "₹1,250.00 received from Priya Sharma · Wallet balance ₹13,700.00"
Good:  "Withdrawal of ₹5,000.00 failed. The money is back in your wallet. Tap to see why."
Bad:   "You have a new notification"
Bad:   "Transaction TXN-8842-K status changed to SUCCEEDED"
```
Write for a person, include the amount and the counterparty where safe, and state what happened to the money.

## Common mistakes
- Notification permission requested on first launch, denied, and never recoverable.
- Push says completed, app says processing.
- Full account number or OTP visible in a lock-screen preview.
- Deep link to a screen the user is not authorized for, showing an error after login.
- Every transaction generating a separate push during a bulk operation.
- Security notifications that users can disable.
- Marketing pushes on the same channel as transaction alerts, causing users to disable both.
- No in-app centre, so a dismissed push loses the information permanently.
- Notification content that leaks the balance on a shared device with no privacy option.

## Review checklist
- [ ] Categories defined; security and failure alerts non-disableable
- [ ] No sensitive data in push previews; privacy option honoured
- [ ] Deep links resolve to the authorized record
- [ ] Notification state matches in-app state
- [ ] Success notified only on terminal state
- [ ] Batching and rate limiting for bursts
- [ ] In-app notification centre mirrors pushes
- [ ] Permission primed in context; denial handled with alternatives
- [ ] Marketing separated and opt-in
