# Error Handling

## Purpose
Turn every failure into a known, typed, actionable outcome — for the caller, for the operator, and for the retry machinery — without leaking internals.

## Principles
- An unclassified error is an unhandled error.
- The most dangerous error in fintech is the one that is caught and ignored.
- Three audiences, three messages: the user gets guidance, the developer gets detail, the machine gets a stable code.
- **A failure to know the outcome is not a failure of the operation.** Model it separately.

## Error taxonomy

| Class | Retryable | HTTP | Examples |
| --- | --- | --- | --- |
| `ValidationError` | No | 400/422 | Bad amount, malformed IFSC |
| `AuthenticationError` | No | 401 | Invalid or expired credentials |
| `AuthorizationError` | No | 403/404 | Not your resource, insufficient permission |
| `NotFoundError` | No | 404 | Unknown id |
| `ConflictError` | No | 409 | Idempotency reuse, illegal state transition |
| `BusinessRuleError` | No | 422 | Insufficient balance, limit exceeded, KYC required |
| `RateLimitError` | Yes, later | 429 | Throttled |
| `ProviderError` | Depends on code | 502 | Provider rejected |
| `ProviderTimeoutError` | **Never blindly** | 504 | **Outcome unknown** |
| `TransientError` | Yes | 503 | DB connection lost, network blip |
| `InternalError` | No | 500 | Bug |

Every custom error carries: a stable `code`, an `httpStatus`, `retryable`, a `userMessage`, a `correlationId`, and structured `context` for logs.

## Rules

1. **Never `catch {}`** — empty catches, or catches that only log and continue on a money path, are defects.
2. **Catch narrowly**: catch the specific failure you can handle; let the rest propagate to a central handler.
3. **Wrap, do not lose**: preserve the cause (`{ cause: err }` / `initCause`) so the stack survives translation.
4. **One central error handler** maps typed errors to HTTP responses. Controllers do not build error responses.
5. **Never expose** stack traces, SQL, internal ids, provider payloads or framework details to clients.
6. **Provider timeouts are a distinct type** and must not be swallowed into a generic failure; they set the transaction to an unknown/reconcile state. -> `external-services.md`
7. **Every error response includes the correlation id** so support can find the log line.
8. **User messages are actionable and honest**: what happened, whether money moved, what to do next. -> `../../fintech-platform-uiux/references/error-states.md`
9. **Fail closed on security and money**: if you cannot verify a signature, a permission or a balance, refuse.
10. **Do not retry inside a catch block on a money path** without an idempotency key and a retry policy. -> `retry-strategy.md`

## Implementation guidance

```ts
export class AppError extends Error {
  constructor(
    readonly code: string,
    readonly httpStatus: number,
    readonly userMessage: string,
    readonly retryable: boolean,
    readonly context: Record<string, unknown> = {},
    options?: { cause?: unknown },
  ) { super(code, options); }
}

export class InsufficientFunds extends AppError {
  constructor(walletId: string, requiredMinor: bigint, availableMinor: bigint) {
    super('INSUFFICIENT_FUNDS', 422,
      'You do not have enough available balance for this transaction.',
      false, { walletId, requiredMinor: String(requiredMinor), availableMinor: String(availableMinor) });
  }
}

export class ProviderTimeout extends AppError {
  constructor(provider: string, operation: string, ref: string) {
    super('PROVIDER_TIMEOUT', 504,
      'We could not confirm this transaction yet. We will update you shortly — do not retry.',
      false, { provider, operation, ref });   // retryable=false: resolution is by reconciliation, not retry
  }
}
```

Central handler:
```ts
app.use((err, req, res, _next) => {
  const correlationId = als.get('correlationId');
  if (err instanceof AppError) {
    logger[err.httpStatus >= 500 ? 'error' : 'warn']({ event: 'request.failed', code: err.code, ...err.context, correlationId }, err.message);
    return res.status(err.httpStatus).json({ error: { code: err.code, message: err.userMessage, correlation_id: correlationId } });
  }
  logger.error({ event: 'request.unhandled', err, correlationId }, 'unhandled error');
  return res.status(500).json({ error: { code: 'INTERNAL_ERROR', message: 'Something went wrong on our side. Please try again.', correlation_id: correlationId } });
});
```

## The "did money move?" rule
Every error message on a money path must implicitly or explicitly answer it:
- "Your payment was declined. No money was deducted." — definite failure.
- "We could not confirm your transfer. Do not retry; we will update you within 30 minutes. Reference TXN-8842." — unknown outcome.
- "Insufficient balance. Nothing was charged." — pre-flight rejection.

Never write "Something went wrong" on a transfer screen. It is the one place ambiguity costs the most.

## Common mistakes
- `try { ... } catch (e) { console.log(e) }` around a wallet debit.
- Catching all exceptions and returning 200 with `{ success: false }`, so clients and monitoring see success.
- Mapping every failure to 500, making retryability undecidable.
- Returning the provider's raw error text (which sometimes contains ids or PII).
- Losing the original error when re-throwing.
- Treating a timeout as a failure and releasing a hold.
- Business outcomes logged as `error`, drowning genuine alerts.
- Generic "try again" on an operation that must not be retried.

## Review checklist
- [ ] Typed error hierarchy with stable codes and retryability
- [ ] No empty or log-only catches on money paths
- [ ] Causes preserved through wrapping
- [ ] Central handler; no ad-hoc error responses
- [ ] No internal detail leaked to clients
- [ ] Timeout/unknown outcome modelled distinctly and not retried blindly
- [ ] Correlation id in every error response
- [ ] User messages state whether money moved and what to do next
- [ ] Fail-closed on security and financial checks
