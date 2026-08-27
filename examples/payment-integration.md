# Example — Payment Provider Integration

Integrating a PSP correctly, with the questions that must be answered before writing code.

**Task:** accept card and UPI payments through a new provider.

---

## The prompt

```
Integrate Stripe for card payments. We already have Razorpay for UPI.
Use the fintech-engineer skill.
```

---

## Step 1 — Verify, do not assume

Claude must not invent provider behaviour. Before designing:

```
I need to confirm these from the Stripe docs or an existing client, not assume them:
  - Idempotency: header name, scope, retention window          [UNKNOWN]
  - Webhook signature scheme and tolerance window              [UNKNOWN]
  - The exact status values, including terminal ones           [UNKNOWN]
  - Whether partial capture is possible for our use case       [UNKNOWN]
  - Refund window and whether fees are returned                [UNKNOWN]
  - Settlement timing and report format for reconciliation     [UNKNOWN]
  - Rate limits                                                [UNKNOWN]
```
Each is checked against the vendor documentation or the SDK, then relabelled CONFIRMED with a citation, or raised with the user.

## Step 2 — Design the flow

```
1. Validate + authorize.                                          [our system]
2. INSERT payment (status=PROCESSING, our_ref, idempotency_key).  COMMIT.
3. Call Stripe with our_ref as the Idempotency-Key.
4a. Success           -> store provider_ref, stay PROCESSING (money not confirmed).
4b. 4xx business      -> terminal FAILED with a mapped reason.
4c. 5xx / timeout     -> status UNKNOWN, schedule a status check. Never FAILED.
5. Customer completes 3DS.
6. Confirmation arrives by webhook AND/OR our status poll — whichever wins,
   the other is a no-op via a guarded transition.
7. Guarded PROCESSING -> SUCCEEDED, credit wallet + ledger, one transaction.
8. Daily reconciliation against Stripe's balance transactions.
```

## Step 3 — The adapter

```ts
export class StripeProvider implements PaymentProvider {
  readonly name = 'stripe';

  async createCharge(req: ChargeRequest, idempotencyKey: string): Promise<ProviderResult> {
    const res = await this.http.post('/v1/payment_intents', toStripe(req), {
      timeout: 15_000,
      headers: { 'Idempotency-Key': idempotencyKey },
    });
    return this.map(res.data, req);
  }

  async fetchCharge(providerRef: string) {                 // the truth source after a timeout
    const res = await this.http.get(`/v1/payment_intents/${providerRef}`, { timeout: 10_000 });
    return this.map(res.data);
  }

  private map(d: any, req?: ChargeRequest): ProviderResult {
    // verify what came back matches what we asked for
    if (req && (BigInt(d.amount) !== req.amountMinor || d.currency.toUpperCase() !== req.currency)) {
      throw new ProviderResponseMismatch(this.name, d.id);
    }
    return { providerRef: d.id, status: mapStatus(d.status), amount: Money.of(d.amount, d.currency), raw: redact(d) };
  }
}

function mapStatus(s: string): ProviderResult['status'] {
  switch (s) {
    case 'succeeded':                       return 'SUCCEEDED';
    case 'processing':
    case 'requires_action':
    case 'requires_confirmation':           return 'PENDING';
    case 'canceled':                        return 'FAILED';
    default:
      alert('provider.unknown_status', { provider: 'stripe', status: s });
      return 'UNKNOWN';                     // never default to FAILED
  }
}
```

The interface is **ours**; Stripe's DTOs never reach the domain or the API.

## Step 4 — Webhook handler

Per `../skills/fintech-engineer/references/webhook-security.md`, all of these or it is not done:
- Raw body used for signature verification (configure the body parser accordingly).
- Constant-time comparison; two secrets accepted during rotation.
- Timestamp tolerance enforced.
- `UNIQUE (provider, event_id)` — every event persisted before processing.
- Amount and currency matched against the local payment record before crediting.
- Guarded transition; credit only when `rowCount === 1`.
- Unknown event types logged and acked with 200.
- Fast ack, async processing, DLQ, backlog monitoring.

## Step 5 — Multi-provider concerns

Now that there are two providers:
- Routing rules in one place, observable: which provider for which instrument/amount/geography.
- Per-provider fees, limits, refund windows and settlement timing modelled — not assumed identical.
- **Never fail over after a timeout.** Only before the call, or after a confirmed terminal failure.
- Reconciliation runs per provider, and a payment must be traceable to exactly one.
- Metrics and alerts labelled by provider — an outage at one must be visible independently.

## Step 6 — Test

- Contract tests against recorded fixtures for **every** documented status.
- Sandbox integration tests: success, decline, 3DS challenge, timeout.
- Simulated: timeout-then-success, timeout-then-failure, duplicate webhook, out-of-order webhook, amount mismatch, invalid signature.
- Never live credentials in the default test run.

## Step 7 — Operate

- Startup asserts the mode (test vs live) and logs it.
- Metrics: success rate and value by provider; latency; error codes; webhook backlog.
- Alerts: success-rate drop, unknown status value seen, webhook failures, unresolved `UNKNOWN` past SLA.
- Reconciliation job against Stripe's daily report, with an exception queue.

---

## The failure modes to design for explicitly

| Failure | Correct behaviour |
| --- | --- |
| Timeout on create | UNKNOWN; status query; never a second charge |
| Webhook before our record exists | Persist the event, retry processing; never invent a payment |
| Webhook amount ≠ our record | Do not process; flag for reconciliation |
| Duplicate webhook | Unique event id; one effect |
| `succeeded` then a late `processing` | Terminal state not regressed |
| Stripe returns a status we do not know | UNKNOWN + alert, not FAILED |
| Our DB write fails after their success | Row stays PROCESSING; reconciler resolves |
