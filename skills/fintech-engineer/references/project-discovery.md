# Project Discovery

## Purpose
Build an accurate model of the actual system before changing anything that touches money, identity or data. Most fintech defects introduced by an assistant come from acting on a guessed architecture.

## Principles
- Read before you write. Always.
- One file never tells you how a flow works; it tells you how one step looks.
- The schema and the migrations are the most honest documentation in the repo.
- Tests describe intended behaviour; absence of tests on a money path is itself a signal.
- Configuration, not code, decides most security outcomes (CORS, rate limits, TLS, secrets, isolation level).

## Rules
- **Never modify a financial flow after inspecting only one file.**
- Trace at least one complete request end to end before editing it: route → middleware → controller → service → repository → DB → events/jobs → response.
- Identify the money representation in use before writing any arithmetic.
- Identify how authorization is actually enforced before adding an endpoint.
- If you cannot find something (rate limiting, idempotency, audit log), search for it explicitly and record `UNKNOWN` rather than assuming absence or presence.

## Discovery checklist

### 1. Shape of the project
- Language, runtime and version; monolith vs services; package manager
- `package.json` / `pom.xml` / `build.gradle` / `requirements.txt` / `go.mod`
- Scripts: build, test, lint, typecheck, migrate, seed, start
- Monorepo layout, shared packages, internal libraries

### 2. Configuration and environments
- `.env.example`, config modules, feature flags, per-environment overrides
- Where secrets come from (vault, env, cloud secret manager) — never read actual secret values
- Provider sandbox vs live switching and how environment is detected

### 3. Data layer
- Schema: tables/collections, columns, types, nullability, defaults
- **Money columns**: exact type, precision, scale — or the minor-unit convention
- Constraints: PK, FK, unique, check; indexes; partial/unique-where indexes
- Migration tool and history; anything applied manually
- Isolation level configured, and whether it is the DB default
- Soft-delete conventions on financial records (a red flag if present)

### 4. Domain code
- Models/entities and their invariants
- Services containing money logic; where balances are mutated
- Repository/DAO layer; raw SQL vs ORM; any string-built queries
- The transaction/state machine: enum values, allowed transitions, terminal states

### 5. API surface
- Routes and their HTTP methods; public vs authenticated vs admin
- Request validation: where and with what
- Response shapes and error format
- Versioning strategy

### 6. Identity and access
- Authentication mechanism: sessions, JWT, OAuth; token lifetime; refresh; revocation
- Middleware chain and its ordering; which routes bypass it
- Authorization model: roles, permissions, ownership checks, tenancy scoping
- Admin/internal endpoints and how they are protected

### 7. Asynchronous work
- Queues, topics, consumers; delivery guarantees; DLQs
- Cron/scheduled jobs; locking; what happens on overlap or missed runs
- Event publication and consumers

### 8. External integrations
- Payment/payout/KYC/SMS providers; client wrappers; timeouts; retries
- Webhook endpoints: signature verification, dedupe, ordering
- Sandbox credentials and how tests avoid live calls

### 9. Caching
- What is cached, TTLs, invalidation, and whether any balance or limit is cached

### 10. Operations
- Logging library, format, levels, redaction
- Metrics, tracing, error tracker
- Deploy pipeline, rollback mechanism, migration timing relative to deploy

### 11. Tests
- Frameworks, layout, how the DB is provided, how providers are mocked
- Coverage of money paths specifically: duplicates, concurrency, failures

## Implementation guidance
Fast orientation commands (adapt to the stack):

```bash
# structure and stack
ls -la; cat package.json 2>/dev/null || cat pom.xml 2>/dev/null
# money representation
grep -rniE "decimal|numeric|bigdecimal|amount_minor|amount_cents|money" --include=*.sql --include=*.ts --include=*.java | head -40
# balance mutation sites
grep -rniE "balance\s*[-+]?=|update .*balance|increment|decrement" src/ | head -40
# authorization enforcement
grep -rniE "authoriz|permission|role|isAdmin|ownerId|tenant" src/ | head -40
# idempotency
grep -rniE "idempoten|request_id|dedup|unique.*reference" . | head -30
# external calls
grep -rniE "axios|fetch\(|HttpClient|RestTemplate|WebClient|requests\." src/ | head -40
# webhooks
grep -rniE "webhook|signature|hmac|x-.*-signature" src/ | head -30
```

Then read, in order: the migration that created the money tables, the service that mutates balances, the auth middleware, and one webhook handler. That quartet reveals most of a fintech system's real design.

## Common mistakes
- Assuming an ORM is used everywhere and missing a raw-SQL path.
- Assuming a global auth middleware covers all routes without checking the exclusion list.
- Assuming money is stored as decimal because one column is, while another service uses floats.
- Reading the entity but not the migration, and missing a DB-level default or check constraint.
- Believing an in-code comment over the schema.

## Review checklist
- [ ] Full request path traced for the flow being changed
- [ ] Money representation confirmed from the schema
- [ ] Constraints and indexes on affected tables listed
- [ ] Auth and authorization mechanism confirmed, not assumed
- [ ] Jobs, queues and cache interactions with this data identified
- [ ] External provider behaviour located in code or docs
- [ ] Existing tests for this area read
- [ ] Unknowns recorded explicitly
