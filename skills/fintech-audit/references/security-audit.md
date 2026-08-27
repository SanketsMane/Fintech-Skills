# Security Audit

## Purpose
Find the security defects that matter in a financial system, with evidence, before an attacker does.

## Scope of this file
Broad application security. Authentication and authorization have dedicated files: `authentication-audit.md`, `authorization-audit.md`. API surface: `api-audit.md`. Data: `privacy-audit.md`. Dependencies: `dependency-audit.md`.

## Order of investigation
Highest base rate first:
1. Authorization / IDOR — most common serious finding
2. Client-controlled amounts and mass assignment
3. Webhook verification
4. Injection (SQL/NoSQL/command/SSRF)
5. Secrets exposure
6. Authentication weaknesses and session handling
7. Rate limiting on auth/OTP/payment
8. Sensitive data in logs and error responses
9. File upload handling
10. CORS, headers, debug endpoints

## What to check, with the evidence to find

### Client-controlled financial values
The single most direct money-theft vector.
```bash
grep -rniE "req\.(body|query|params)\.(amount|price|total|fee|discount|cashback|commission)" src/
```
If any of these reaches a calculation or a database write without server-side recomputation, that is CRITICAL.

### Mass assignment
```bash
grep -rniE "\.(update|create|save)\((req\.body|body|dto)\)" src/
grep -rniE "additionalProperties|strict\(\)|whitelist|forbidNonWhitelisted" src/
```
Check whether `role`, `status`, `balance`, `kycTier`, `userId`, `tenantId` can be set by the client.

### Injection
```bash
grep -rniE "query\(.*\$\{|query\(.*\+ *(req|user|params)" src/       # SQL interpolation
grep -rniE "queryRaw|\.raw\(|literal\(|createQueryBuilder.*where\(.*\$\{" src/
grep -rniE "\\\$where|\\\$expr|mapReduce" src/                        # NoSQL
grep -rniE "exec\(|execSync|spawn\(.*shell|system\(" src/             # command
grep -rniE "axios\.get\((req|url|body)|fetch\((req|url|body)" src/    # SSRF candidates
```

### Webhook verification
```bash
grep -rniE "webhook" -l src/ | xargs grep -lniE "signature|hmac|verify" 
```
A webhook route with no signature check is CRITICAL. Also verify: raw body used, constant-time comparison, timestamp checked, event deduped, payload amount matched to the local record.

### Secrets
```bash
grep -rniE "(api[_-]?key|secret|password|token|private[_-]?key)\s*[:=]\s*['\"][A-Za-z0-9/+_-]{16,}" --exclude-dir=node_modules .
git log --all -p 2>/dev/null | grep -niE "sk_live|api[_-]?key\s*=" | head
```
Also check client bundles, mobile config, Dockerfiles, CI YAML and `.env` files in the repo.

### Sensitive data in logs
```bash
grep -rniE "log.*(req\.body|password|otp|token|card|cvv|pan|aadhaar|ssn|account_number)" src/
grep -rniE "redact|sanitize|censor" src/     # is there a redaction layer at all?
```

### Error disclosure
```bash
grep -rniE "res\.(json|send)\(.*(err|error)\b" src/
grep -rniE "stack|err\.message" src/ | grep -iE "res\.|response"
```

### CORS and headers
```bash
grep -rniE "cors\(|Access-Control-Allow-Origin" src/
grep -rniE "helmet|Strict-Transport|Content-Security-Policy|X-Frame-Options" src/
```
`origin: true` or reflection with credentials is a finding.

### Uploads
```bash
grep -rniE "multer|upload|createWriteStream|putObject" src/
```
Check: content-type validated by content, size cap, filename regenerated, storage private, no execution, path traversal prevented.

### Debug and admin surface
```bash
grep -rniE "actuator|/debug|/admin|graphiql|playground|swagger|introspection" src/ config/
```
Check whether these are reachable in the production configuration.

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Client-supplied amount used for a charge/credit | CRITICAL |
| Missing webhook signature verification | CRITICAL |
| SQL injection on any path | CRITICAL |
| Live secret in the repo or a client bundle | CRITICAL |
| Cross-user financial data access | CRITICAL |
| Mass assignment reaching role/balance/status | CRITICAL |
| SSRF reachable from a user-supplied URL | HIGH |
| PII/tokens in logs | HIGH |
| No rate limiting on auth/OTP | HIGH |
| Permissive CORS with credentials | HIGH |
| Missing security headers | MEDIUM |
| Verbose errors to clients | MEDIUM |
| Debug endpoint reachable in production | HIGH |

## Rules
1. Verify a control's absence by searching for it in middleware, base classes, decorators, config and gateway rules before reporting it missing.
2. Never exploit a live system. Demonstrate reachability by reading code.
3. Do not report framework defaults as findings without checking the configuration.
4. Distinguish VULNERABILITY (reachable) from MISSING PROTECTION (control absent, exploitability unproven).
5. Quote the code. A grep hit is a lead, not a finding.

## Common mistakes
- Reporting "no CSRF protection" on a bearer-token API with no cookie fallback — check first.
- Reporting missing authentication when a global middleware provides it.
- Reporting every dependency CVE without reachability analysis.
- Treating a `.env.example` as a leaked secret.
- Missing the one raw-SQL call in an otherwise ORM-based codebase.
- Assuming a WAF exists because someone mentioned one.

## Checklist
- [ ] Client-controlled amounts traced to server recomputation
- [ ] Mass assignment tested against privileged fields
- [ ] Every injection surface examined, including SSRF and traversal
- [ ] Webhook verification, dedupe and amount matching confirmed
- [ ] Secret scan across code, history, bundles and CI
- [ ] Log redaction layer present and covering headers/bodies/errors
- [ ] Error responses free of internals
- [ ] CORS, headers, uploads and debug surface checked against production config
- [ ] Each finding labelled reachable or not, with evidence
