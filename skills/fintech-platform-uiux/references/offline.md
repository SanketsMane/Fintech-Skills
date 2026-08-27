# Offline and Connectivity

## Purpose
Behave correctly when the network is missing, slow or intermittent — without ever letting a user believe a transaction happened when it did not.

## The financial rule
**Never queue a money movement locally for later submission.** Offline-first is right for notes and drafts; it is wrong for payments. If the request cannot reach the server, the user must know it did not happen.

The dangerous case is not "no connection" — it is **connection lost after the request was sent**. Then the outcome is unknown, and the UI must say so rather than assume failure. -> `../../fintech-engineer/references/external-services.md`

## Rules

1. **Detect and communicate connectivity** with a persistent banner, not a toast. -> `toast.md`
2. **Cached financial data is labelled as of a time** and visually marked as stale. Never present cached balances as live.
3. **Disable actions that require the network**, with an explanation rather than a silent failure.
4. **Never optimistically record a transaction locally.**
5. **If a request was sent and the connection dropped**, show the unknown state: "We couldn't confirm this — do not retry. We'll update you." Provide a reference and a status-check path.
6. **On reconnect, refresh authoritative data** (balance, transaction statuses) before allowing new money actions.
7. **Preserve form input** across a connectivity loss — the user should not retype a payment form.
8. **Distinguish "you are offline" from "our servers are unreachable" from "this request timed out."** They need different messages and different actions.
9. **Slow connections need the same care as no connection**: timeouts, progress messaging, and no infinite spinners. -> `loading.md`
10. **Retry must be explicit and safe** — an automatic retry of a money request without idempotency is a duplicate-payment bug.

## What can work offline
| Feature | Offline |
| --- | --- |
| View cached balance | Yes, labelled stale |
| View cached transactions | Yes, labelled stale |
| View a saved receipt / statement | Yes |
| Draft a transfer (not submit) | Yes, saved locally |
| Submit a payment | **No** |
| Withdraw / payout | **No** |
| KYC upload | Queue the file only with an explicit "will upload when online" state |
| Login | No (unless a biometric unlock of a cached session, with server validation on reconnect) |

## Patterns

**Offline banner**
```
  ⚠ You're offline — showing information from 09:21. Some actions are unavailable.
```

**Action blocked**
```
  [ Send ₹1,250.00 ]  (disabled)
  You need an internet connection to send money.
```

**Connection lost mid-request**
```
  ⚠ Connection lost
     We couldn't confirm whether your transfer went through.
     Your money is safe. Do not try again — we'll update you shortly.
     Reference TXN-8842-K
     [ Check status ]
```

## Mobile specifics
- Handle app backgrounding during a request: on resume, re-check the transaction status before rendering anything.
- Handle airplane mode, carrier handover and VPN drops — all produce mid-request failures.
- Do not rely on the OS reachability flag alone; a captive portal reports "connected".
- React Native: `NetInfo` for state, but always confirm with an actual request before enabling money actions.
-> `mobile.md`

## Common mistakes
- Optimistically adding a transaction to the local list, which then disappears on refresh.
- Cached balance shown as current, so the user spends money they no longer have.
- Auto-retrying a payment request on reconnect, creating a duplicate.
- Treating a dropped connection as a definite failure and telling the user nothing happened — when it may have.
- Form cleared when the network fails.
- Full-screen "no internet" state that hides data the user could still read.
- A toast for offline status that vanishes, leaving no indication.
- No distinction between offline, server down and timeout.

## Review checklist
- [ ] Persistent connectivity banner; cached data labelled with "as of"
- [ ] Money actions disabled offline with an explanation
- [ ] No local queuing or optimistic recording of money movement
- [ ] Mid-request connection loss shows an unknown state with a reference and no retry
- [ ] Authoritative refresh on reconnect before new actions
- [ ] Form input preserved
- [ ] Offline / server-unreachable / timeout distinguished
- [ ] Background-resume re-checks transaction status
