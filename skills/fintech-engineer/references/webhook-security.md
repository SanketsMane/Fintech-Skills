# Webhook Security

## Purpose
Receive provider callbacks safely. A webhook endpoint is an unauthenticated, internet-facing entry point that credits money — treat it as the highest-risk route in the system.

## Principles
- The payload is a **claim**, not a fact. Verify it, then verify against your own record or the provider's API.
- Delivery is at-least-once, unordered, and may be delayed by hours. Design for all three.
- The endpoint must be fast; heavy work belongs in a queue.

## Rules

1. **Verify the signature on the raw body**, before parsing. Any body-parser that re-serializes JSON breaks signature verification and tempts developers to disable it.
2. **Constant-time comparison** of signatures. Support two secrets during rotation.
3. **Reject stale timestamps** (typically ±5 minutes) to prevent replay of a captured request.
4. **Dedupe on the provider's event id** with a unique constraint. Store every event received, processed or not.
5. **Make the effect idempotent** independently of dedupe: guarded state transitions, unique constraints on the resulting credit.
6. **Never trust amounts, statuses or currencies from the payload alone** for a credit decision. Match against your own pending record; on any mismatch, do not process — flag for reconciliation.
7. **Handle out-of-order events**: never regress a terminal state; compare provider timestamps/sequence numbers; ignore older events.
8. **Handle events for unknown entities**: the webhook may arrive before your own record is committed. Store the event, return 200, and retry processing — do not create money from an unmatched event.
9. **Ignore unknown event types gracefully** (log + 200), so a provider adding an event type does not cause a retry storm.
10. **Return quickly**: acknowledge with 200 after persisting the event; process asynchronously. Return non-2xx only when you want a redelivery.
11. **Restrict by IP allowlist where the provider publishes one**, as a second layer — never as the only one.
12. **Never expose webhook URLs with secrets in the path** and never disable TLS verification.

## The safe handler shape

```ts
app.post('/webhooks/psp',
  express.raw({ type: 'application/json', limit: '1mb' }),   // RAW body
  async (req, res) => {
    const raw = req.body as Buffer;
    const sig = req.header('X-PSP-Signature') ?? '';
    const ts  = Number(req.header('X-PSP-Timestamp') ?? 0);

    if (Math.abs(Date.now() / 1000 - ts) > 300) return res.status(400).send('stale');
    if (!verifySignature(raw, ts, sig)) {
      log.warn({ event: 'webhook.signature_invalid', provider: 'psp' });
      return res.status(401).send('invalid signature');       // do not explain why
    }

    const event = JSON.parse(raw.toString('utf8'));
    try {
      await db.insert('webhook_events', {
        provider: 'psp', event_id: event.id, type: event.type,
        payload: event, received_at: new Date(), status: 'RECEIVED',
      });                                                     // UNIQUE (provider, event_id)
    } catch (e) {
      if (isUniqueViolation(e)) return res.status(200).send('duplicate');
      throw e;
    }
    await queue.publish('webhook.process', { provider: 'psp', eventId: event.id });
    return res.status(200).send('ok');                        // ack fast
  });
```

Signature verification:
```ts
function verifySignature(raw: Buffer, ts: number, provided: string) {
  const payload = Buffer.concat([Buffer.from(`${ts}.`), raw]);
  return SECRETS.some(secret => {
    const expected = crypto.createHmac('sha256', secret).update(payload).digest();
    const given = Buffer.from(provided, 'hex');
    return given.length === expected.length && crypto.timingSafeEqual(given, expected);
  });
}
```

Processing (asynchronous, idempotent):
```ts
async function process(eventId: string) {
  const ev = await claimEvent(eventId);                   // UPDATE ... WHERE status='RECEIVED' RETURNING *
  if (!ev) return;                                        // already claimed by another worker

  const payment = await findByProviderRef(ev.payload.payment_id);
  if (!payment) return await defer(ev, 'UNMATCHED');       // retry later; never invent a payment

  if (payment.amountMinor !== BigInt(ev.payload.amount) || payment.currency !== ev.payload.currency) {
    return await flagForReconciliation(ev, payment, 'AMOUNT_MISMATCH');   // never auto-credit
  }
  if (isOlderThanCurrentState(ev, payment)) return await markProcessed(ev, 'STALE');

  await db.transaction(async tx => {
    const moved = await tx.execute(
      `UPDATE payments SET status='SUCCEEDED', provider_ref=$2 WHERE id=$1 AND status='PROCESSING'`,
      [payment.id, ev.payload.provider_ref]);
    if (moved.rowCount === 1) await creditWallet(tx, payment);   // credit only when we won the transition
    await tx.execute(`UPDATE webhook_events SET status='PROCESSED' WHERE id=$1`, [ev.id]);
  });
}
```

## Outbound webhooks (if you send them)
Sign your payloads the same way, include a timestamp and an event id, retry with exponential backoff and a cap, expose a replay endpoint, and enforce SSRF controls on subscriber URLs. -> `injection-prevention.md`

## Common mistakes
- Verifying the signature against a re-serialized JSON body.
- Signature verification disabled in staging and shipped that way.
- `==` comparison of signatures.
- No dedupe, so a provider retry credits the wallet twice.
- Trusting `event.amount` and crediting it without matching the local record — the classic forged-webhook money theft.
- Returning 500 on an unknown event type, causing endless retries and eventual endpoint disablement.
- Doing all processing synchronously, timing out, and receiving duplicate deliveries as a result.
- Assuming order: processing `succeeded` then applying a late `pending` and reopening a settled transaction.
- Storing the secret in the URL path.

## Review checklist
- [ ] Raw body used for verification; parser configured accordingly
- [ ] Constant-time comparison; rotation supported
- [ ] Timestamp freshness enforced
- [ ] Unique constraint on (provider, event_id); every event persisted
- [ ] Effects idempotent via guarded transitions and unique constraints
- [ ] Amount/currency/status matched against the local record before crediting
- [ ] Out-of-order and unmatched events handled without inventing state
- [ ] Unknown event types acknowledged, not errored
- [ ] Fast ack, async processing, bounded retries, DLQ
- [ ] Failures alert; unprocessed events monitored
