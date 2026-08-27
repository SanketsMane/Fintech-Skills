# Logging

## Purpose
Produce logs that make an incident solvable, without leaking anything that must not leave the system.

## Principles
- Logs are structured data, not sentences. If you cannot filter it, it is not useful at 3am.
- Every log line on a money path carries the identifiers needed to join it to everything else.
- The redaction layer is infrastructure, not developer discipline.

## Rules

1. **Structured JSON** with consistent field names across services: `timestamp`, `level`, `message`/`event`, `correlation_id`, `user_id`, `transaction_id`, `service`, `env`.
2. **Event names, not prose**: `payout.initiated`, `webhook.signature_invalid`, `wallet.debit_failed`. Greppable, aggregatable, stable.
3. **Never log**: passwords, OTPs, full tokens/JWTs, API keys, webhook secrets, full PAN, CVV, PIN, full government ids, full bank account numbers, session ids, or raw request bodies on sensitive endpoints. -> `pii-protection.md`
4. **Redact centrally** by key name and by pattern, applied to nested objects, headers, error objects and third-party client logs.
5. **Log money as minor units plus currency**, as a string or integer — never a float, never a formatted display string.
6. **Log both sides of an external call**: request (redacted, with the idempotency key), and response (status, provider ref, duration, error code).
7. **Log decisions, not just outcomes**: why a request was rejected (`reason_code`), which rule fired, which limit was hit.
8. **Levels mean something**:
   - `error` — needs human attention, ideally alerting
   - `warn` — unexpected but handled (signature mismatch, retry exhausted on a read)
   - `info` — business milestones (transaction created, payout settled)
   - `debug` — development detail, off in production
9. **No stack traces to clients**, ever; full stack traces to logs, always.
10. **Retention and access**: logs are access-controlled, retained per policy, and separate from the audit trail.

## Implementation guidance

```ts
const logger = pino({
  level: process.env.LOG_LEVEL ?? 'info',
  redact: {
    paths: [
      'req.headers.authorization', 'req.headers.cookie', '*.password', '*.otp',
      '*.token', '*.accessToken', '*.refreshToken', '*.apiKey', '*.secret',
      '*.pan', '*.cardNumber', '*.cvv', '*.accountNumber', '*.aadhaar', '*.ssn',
      'req.body.password', 'req.body.otp',
    ],
    censor: '[REDACTED]',
  },
  base: { service: process.env.SERVICE_NAME, env: process.env.NODE_ENV },
});

// good
logger.info({
  event: 'payout.initiated', payoutId, walletId,
  amountMinor: amount.toString(), currency,
  beneficiaryMasked: mask.account(beneficiary.accountNumber),
  idempotencyKey, correlationId,
}, 'payout initiated');

// bad - leaks everything, unfilterable, float money
console.log('Payout for user ' + JSON.stringify(user) + ' amount ' + amount);
```

What to log on a provider call:
```ts
logger.info({ event: 'psp.request', provider, operation, idempotencyKey, correlationId });
logger.info({ event: 'psp.response', provider, operation, httpStatus, providerRef,
              providerStatus, durationMs, errorCode: err?.code, correlationId });
```

## What to log at each stage of a money flow
- Request received: actor, endpoint, correlation id, idempotency key (not the body)
- Validation failure: field names and reason codes, not values
- Authorization denial: actor, resource, required permission
- Transaction created: id, type, amount, currency, status
- Provider call: as above
- State transition: from, to, trigger, rowCount outcome
- Ledger posting: transaction id, entry count, balanced check result
- Terminal outcome: final status, duration, provider ref

## Common mistakes
- Logging the whole `req.body` on a card, KYC or auth endpoint.
- Logging the JWT for "debugging" and shipping it to a log aggregator with broad access.
- String-concatenated logs that cannot be queried.
- No correlation id, making it impossible to follow one transaction across services.
- Error logged and swallowed with no context about what was being attempted.
- Same message text for five different failure causes.
- Debug logging enabled in production for a "temporary" investigation and never turned off.
- Logging at `error` for expected business outcomes (insufficient balance), drowning real alerts.
- Third-party HTTP client's own verbose logging bypassing your redaction.

## Review checklist
- [ ] Structured JSON with consistent field names
- [ ] Stable event names, greppable
- [ ] Central redaction covering headers, bodies, errors and third-party clients
- [ ] Correlation id on every line of a request
- [ ] Money logged as minor units + currency, never floats
- [ ] Provider requests and responses logged with duration and refs
- [ ] Reason codes logged for every rejection
- [ ] Levels used correctly; business outcomes not logged as errors
- [ ] Debug logging off in production
- [ ] No secrets, tokens or PII present in a sample of real production logs
