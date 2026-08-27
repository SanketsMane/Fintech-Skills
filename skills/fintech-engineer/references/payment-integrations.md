# Payment Integrations

## Purpose
Integrate payment gateways, PSPs, banking APIs and payout rails without losing money to timeouts, duplicates or state mismatches.

## Principles
- **You do not control the provider.** Design for their outages, their retries, their surprising states and their eventual consistency.
- Your record is authoritative for *your* intent; **their record is authoritative for whether money moved**. Reconcile the two.
- Never let the client tell you what happened. Verify server-side, always.
- Read the provider's actual documentation and client code; never assume their semantics. Label anything unverified `UNKNOWN`.

## Rules

1. **Create your record first, in `PROCESSING`, with your own reference**, then call the provider with that reference as their idempotency key.
2. **Never trust a client-reported success.** A mobile SDK callback saying "payment succeeded" is a hint to verify, not a fact. Confirm via server-side fetch or webhook before crediting anything.
3. **Set explicit connect and read timeouts** (connect 3–5s, read 10–30s depending on operation). No infinite waits.
4. **Timeout = unknown outcome.** Do not mark failed. Move to a state that triggers a status check. -> `retry-strategy.md`
5. **Only retry idempotent calls**, with the same idempotency key, with exponential backoff and jitter, and only for retryable errors.
6. **Store the provider's reference id** on every transaction, plus the raw response (redacted) for dispute and reconciliation.
7. **Map provider status → your status explicitly**, in one place, with an explicit branch for unknown values that raises an alert rather than defaulting to failure.
8. **Verify the amount and currency** you receive back matches what you requested, before acting on it.
9. **Sandbox and production are separate configurations**, verified at startup; log which mode is active. A test key in production must fail loudly, not silently succeed.
10. **Wrap every provider behind an interface** you own, so the domain does not depend on their DTOs and a second provider can be added.
11. **Handle provider-specific idempotency semantics** — some dedupe for 24h, some per endpoint, some not at all. Verify; do not assume.
12. **Reconcile daily** against the provider's settlement/report file or API. -> `reconciliation.md`

## Canonical flow (collect / charge)

```
1. Validate + authorize the request.                       [your system]
2. INSERT payment (status=PROCESSING, idempotency_key, our_ref).   TX committed.
3. Call provider: create order/intent with our_ref as their idempotency key.
4a. 2xx success        -> record provider_ref, keep PROCESSING (money not confirmed yet).
4b. 4xx business error -> terminal FAILED with the mapped reason.
4c. 5xx / timeout      -> status UNKNOWN; schedule a status check. Never fail it.
5. Customer completes authentication (3DS / UPI / redirect).
6. Confirmation arrives by webhook AND/OR your status poll.
7. Guarded transition PROCESSING -> SUCCEEDED, credit wallet + ledger, all in one TX.
8. Reconcile end of day against the provider's report.
```

Both the webhook and the poll must be safe to run — whichever wins, the other becomes a no-op.

## Payouts (money out) — additional care
- Payouts are frequently irreversible. Require step-up auth, beneficiary verification and (above a threshold) maker-checker. -> `authorization.md`
- Debit and hold the funds **before** calling the provider; release the hold only on confirmed failure.
- A payout in `UNKNOWN` must never be automatically retried — retrying can double-pay. Resolve by status query or reconciliation, then act.
- Store the beneficiary snapshot used at the time of payout; beneficiary records change.

## Provider abstraction

```ts
export interface PaymentProvider {
  readonly name: string;
  createCharge(req: ChargeRequest, idempotencyKey: string): Promise<ProviderResult>;
  fetchCharge(providerRef: string): Promise<ProviderResult>;   // the truth source after a timeout
  refund(providerRef: string, amount: Money, idempotencyKey: string): Promise<ProviderResult>;
  verifyWebhook(raw: Buffer, headers: Record<string, string>): WebhookEvent;
}
export type ProviderResult = {
  providerRef: string;
  status: 'PENDING' | 'SUCCEEDED' | 'FAILED' | 'UNKNOWN';
  amount: Money;
  failureCode?: string;      // provider's code, preserved
  raw: unknown;              // stored redacted
};
```
Status mapping lives in the adapter and is exhaustive:
```ts
function mapStatus(s: string): ProviderResult['status'] {
  switch (s) {
    case 'captured': case 'settled':   return 'SUCCEEDED';
    case 'authorized': case 'created': return 'PENDING';
    case 'failed': case 'cancelled':   return 'FAILED';
    default:
      alert('provider.unknown_status', { s });     // never silently treat as FAILED
      return 'UNKNOWN';
  }
}
```

## Testing
- Unit-test the adapter against recorded fixtures for every documented status.
- Integration-test against the sandbox, including declines, timeouts and 3DS challenges.
- Simulate: timeout then success, timeout then failure, duplicate webhook, out-of-order webhook, amount mismatch.
- Never run tests against live credentials. -> `integration-testing.md`

## Common mistakes
- Crediting the wallet from the client's success callback.
- Calling the provider before creating a local record — a timeout then leaves an untracked charge.
- Treating HTTP 500 or a timeout as a definite failure and releasing the hold.
- Blind retry of a payout, causing a double payment.
- No idempotency key sent to the provider.
- Provider status mapped with a `default: FAILED`, silently mis-stating reality on a new status value.
- Not verifying the returned amount, so a partial capture is recorded as a full one.
- Test keys in production configuration, or live keys in a test suite.
- Storing the full card number or CVV that the provider returned in a debug log.

## Review checklist
- [ ] Local record created before the provider call, with our reference
- [ ] Idempotency key sent and honoured by the provider (verified, not assumed)
- [ ] Timeouts set; unknown outcome modelled, never guessed
- [ ] No client-reported success trusted for a credit
- [ ] Amount/currency verified against the request
- [ ] Status mapping exhaustive with an alert on unknown values
- [ ] Provider reference and redacted raw response stored
- [ ] Payout holds funds before the call; no auto-retry on unknown
- [ ] Sandbox/production separation verified at startup
- [ ] Daily reconciliation in place
