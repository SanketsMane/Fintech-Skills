# API Design

## Purpose
Design financial APIs that are unambiguous, safe to retry, hard to misuse, and possible to evolve without breaking mobile clients you cannot update.

## Principles
- An API contract on a money path is a promise you cannot quietly break — old app versions live for years.
- Explicit beats convenient: currency, precision, status and direction are always spelled out.
- Make the safe usage the easy usage; make the dangerous usage impossible.
- Errors are part of the contract, not an afterthought.

## Rules

1. **Money in payloads**: `{"amount_minor": 125000, "currency": "INR"}` or `{"amount": "1250.00", "currency": "INR"}`. Never a JSON float. Document which one, once, globally.
2. **Every state-changing money endpoint accepts an `Idempotency-Key` header** and honours it. -> `idempotency.md`
3. **`POST` creates; `PUT`/`PATCH` update; `GET` never mutates.** A `GET` that triggers a charge is a defect.
4. **Statuses are enumerated and stable.** Adding a value is a breaking change for exhaustive clients — document it, version it, or make clients tolerant from day one.
5. **Never expose internal or sequential identifiers** for financial resources. Use UUID/ULID public ids.
6. **Filtering and pagination are cursor-based** for transaction lists; offset pagination drifts as rows are inserted and produces duplicated or missing rows in statements.
7. **Responses include the authoritative state**, not a client-computed one — return the resulting balance and status from the server.
8. **Error responses are structured and typed**, with a stable machine code, a user-safe message, and a correlation id. -> `error-handling.md`
9. **Validate at the boundary and reject unknown fields** on money endpoints. -> `input-validation.md`
10. **Version deliberately**: additive changes only within a version; breaking changes get a new version and a documented deprecation window.

## Contract shapes

```jsonc
// POST /v1/payouts     Headers: Idempotency-Key: <uuid>
{
  "amount_minor": 250000,
  "currency": "INR",
  "beneficiary_id": "ben_01H8...",
  "purpose": "SETTLEMENT",
  "metadata": { "invoice": "INV-2031" }
}

// 201 Created
{
  "id": "pyt_01H8...",
  "status": "PROCESSING",              // never "SUCCESS" until it is
  "amount_minor": 250000,
  "fee_minor": 590,
  "net_minor": 249410,
  "currency": "INR",
  "beneficiary_id": "ben_01H8...",
  "created_at": "2026-03-14T09:21:11Z",
  "estimated_completion": "2026-03-14T13:00:00Z",
  "provider_reference": null,
  "correlation_id": "req_9f2c..."
}

// 409 Conflict — same key, different body
{
  "error": {
    "code": "IDEMPOTENCY_KEY_REUSE",
    "message": "This request key was already used with different parameters.",
    "correlation_id": "req_9f2c..."
  }
}
```

Status codes that matter here: `200/201` success, `202` accepted-and-processing, `400` invalid, `401` unauthenticated, `403` not permitted, `404` not found (also for objects the caller may not see), `409` conflict/idempotency/state, `422` business rule rejected, `429` rate limited (with `Retry-After`), `503` provider unavailable.

**`404` vs `403`**: for resources belonging to another user, return `404` so the API does not confirm existence. Be consistent — a mixed policy is itself an enumeration oracle.

## Asynchronous money operations
A payout is not complete when the HTTP call returns. Model it:
- Return `202` + a resource with `PROCESSING`.
- Provide `GET /v1/payouts/{id}` for polling with a documented interval.
- Provide webhooks for completion, and make them idempotent for the receiver.
- Never block an HTTP request waiting for a provider to finish a multi-second operation.

## Evolution rules
Safe: adding an optional request field; adding a response field; adding a new endpoint; relaxing a validation.
Breaking: removing/renaming a field; changing a type (including int → string); changing the meaning of a value; adding a required field; adding an enum value consumed exhaustively; tightening validation; changing an error code; changing pagination semantics.

For mobile, assume the oldest supported app version is still calling you. Maintain a compatibility window and instrument version usage before removing anything.

## GraphQL notes
- Authorization must be enforced per field/resolver, not only at the query root — nested resolvers are the classic IDOR path.
- Depth/complexity limiting and persisted queries are required; otherwise one query can execute an unbounded fan-out.
- Mutations still need idempotency keys.
- Introspection off in production.

## Common mistakes
- `amount: 1250.00` as a JSON number, parsed as a double by one client.
- Returning `success: true` while the payout is still processing.
- Exposing `user_id` as an incrementing integer in a URL, then checking authorization by role only.
- Returning provider error text directly to the client.
- Offset pagination on a statement endpoint.
- Silently changing rounding or fee behaviour without an API version.
- `PATCH /transactions/{id}` allowing arbitrary field updates including `amount` or `status`.
- No `Retry-After` on `429`, so clients hammer harder.

## Review checklist
- [ ] Money fields typed unambiguously with currency
- [ ] Idempotency-Key accepted and enforced on all money mutations
- [ ] Statuses enumerated; async operations return PROCESSING, not success
- [ ] Public ids opaque and non-enumerable
- [ ] Cursor pagination on financial lists
- [ ] Structured errors with stable codes and correlation ids
- [ ] Unknown fields rejected; validation at the boundary
- [ ] Backward compatibility assessed against the oldest live client
- [ ] Authorization enforced per resource, including nested GraphQL resolvers
