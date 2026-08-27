# Secrets Management

## Purpose
Keep provider keys, signing secrets, database credentials and encryption keys out of source, out of logs, and rotatable without downtime.

## Principles
- A secret in git is compromised forever, including in history and in every fork and clone.
- Every secret needs an owner, a rotation procedure, and a blast radius you have thought about.
- Least privilege applies to keys as much as to users: separate keys per environment, per service, per capability.

## Rules

1. **Never commit secrets.** No `.env` in git, no keys in config files, no credentials in CI YAML, no private keys in the repo. `.env.example` contains names and dummy values only.
2. **Never log secrets** — including in request/response debug logging, error objects, and crash reports. Redact by key name and by pattern.
3. **Never send secrets to the client.** Publishable keys only in frontend/mobile bundles; anything decompilable is public.
4. **Separate keys per environment.** Sandbox credentials must not work in production, and production keys must not exist on a developer laptop.
5. **Store in a secret manager** (Vault, AWS/GCP/Azure secret manager, Kubernetes secrets with encryption at rest, or the platform's equivalent). Environment variables are acceptable when injected at runtime by such a system.
6. **Rotate on a schedule and on every suspicion.** Design for rotation: support two valid secrets during the overlap window (especially webhook signing secrets and JWT keys).
7. **Scope keys narrowly**: read-only where possible, restricted to required operations, IP-allowlisted where the provider supports it.
8. **Detect leaks continuously**: secret scanning in CI and on the repo history, plus provider-side alerts.
9. **Treat an exposure as an incident**: revoke first, then investigate. Do not "rotate later".
10. **Encryption keys are managed separately** from application secrets, with envelope encryption and a documented key hierarchy. -> `encryption.md`

## Implementation guidance

```ts
// Fail fast at startup - never silently run with a missing secret
const required = ['DATABASE_URL', 'PSP_SECRET_KEY', 'WEBHOOK_SIGNING_SECRET', 'JWT_PRIVATE_KEY'];
for (const k of required) {
  if (!process.env[k]) throw new Error(`Missing required configuration: ${k}`);
}
// Never: const key = process.env.PSP_SECRET_KEY ?? 'sk_test_fallback';
```

Redaction in logs:
```ts
const SENSITIVE = /(authorization|cookie|password|otp|secret|token|api[_-]?key|card|cvv|pan|account[_-]?number)/i;
function redact(obj: any): any {
  if (typeof obj !== 'object' || obj === null) return obj;
  return Object.fromEntries(Object.entries(obj).map(([k, v]) =>
    [k, SENSITIVE.test(k) ? '[REDACTED]' : redact(v)]));
}
```

Rotation with overlap (webhook secrets):
```ts
const secrets = [process.env.WEBHOOK_SECRET_CURRENT, process.env.WEBHOOK_SECRET_PREVIOUS].filter(Boolean);
const valid = secrets.some(s => timingSafeEqual(sign(rawBody, s), providedSignature));
```

## If a secret leaks
1. Revoke/rotate it at the provider immediately.
2. Deploy the new secret; keep the old one accepted only if required for in-flight verification, with a deadline.
3. Search logs and provider dashboards for use of the old key.
4. Purge it from history if feasible (`git filter-repo`), but assume it is public regardless.
5. Record it as an incident with a timeline. -> `incident-response.md`

## Common mistakes
- `.env` committed once and "removed" in a later commit — still in history.
- Live provider keys in a Postman collection, a Slack message, a Jira ticket, or a screenshot.
- Same key in staging and production, so a staging compromise is a production compromise.
- Debug logging that prints the full request headers, including `Authorization`.
- Secrets baked into a Docker image layer or a mobile app bundle.
- A fallback default secret used when the env var is missing, silently enabling a known key in production.
- Webhook secret rotation with no overlap window, dropping in-flight events.
- Storing production secrets in a shared password manager note with no rotation record.

## Review checklist
- [ ] No secrets in the repo or its history; scanning enabled in CI
- [ ] Required configuration validated at startup with no insecure fallbacks
- [ ] Per-environment keys; production keys absent from developer machines
- [ ] Secrets injected from a managed store at runtime
- [ ] Log redaction covers headers, bodies, errors and crash reports
- [ ] Rotation procedure documented and supports an overlap window
- [ ] Client bundles contain publishable keys only
- [ ] Leak response procedure known and rehearsed
