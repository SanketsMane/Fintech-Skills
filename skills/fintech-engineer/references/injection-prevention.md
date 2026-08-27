# Injection Prevention

## Purpose
Prevent attacker-controlled data from being interpreted as code, query, command or destination — in SQL, NoSQL, shells, templates, and outbound requests.

## Principles
- The fix is always **separation of code and data**, never escaping by hand.
- Parameterize, bind, or use a safe API. Escaping functions are a fallback, not a strategy.
- Injection reaches beyond the obvious: ORM raw fragments, `ORDER BY` clauses, log formats, spreadsheet exports, and outbound URLs.

## SQL injection
```ts
// WRONG
db.query(`SELECT * FROM transactions WHERE user_id = '${userId}' AND status = '${status}'`);
// RIGHT
db.query('SELECT * FROM transactions WHERE user_id = $1 AND status = $2', [userId, status]);
```
- Parameterize every value. ORMs are safe only until someone calls `raw`/`literal`/`queryRaw` with interpolation.
- **Identifiers cannot be parameterized.** Sort columns, table names and directions must come from an allowlist:
```ts
const SORTABLE = { created_at: 'created_at', amount: 'amount_minor' } as const;
const DIRECTION = { asc: 'ASC', desc: 'DESC' } as const;
const col = SORTABLE[req.query.sort] ?? 'created_at';
const dir = DIRECTION[req.query.dir] ?? 'DESC';
```
- `LIKE` patterns: escape `%` and `_` in user input.
- Stored procedures are not automatically safe — dynamic SQL inside them injects the same way.
- Second-order injection: data stored safely then interpolated later is still injection.

## NoSQL injection
```js
// WRONG - body can be { "password": { "$ne": null } }
db.users.findOne({ email: req.body.email, password: req.body.password });
// RIGHT
const email = String(req.body.email);
const user = await db.users.findOne({ email });
await verifyPassword(String(req.body.password), user?.passwordHash);
```
- Cast to primitives before querying; reject objects where a scalar is expected.
- Never pass user input into `$where`, `$expr`, `mapReduce` or aggregation `$function`.
- Validate with a strict schema first. -> `input-validation.md`

## Command injection
```ts
// WRONG
exec(`pdftotext ${filePath} out.txt`);
// RIGHT
execFile('pdftotext', [filePath, 'out.txt']);   // no shell, arguments passed as an array
```
- Avoid the shell entirely. Never build a command string from input.
- Validate file paths against a resolved base directory (path traversal):
```ts
const base = path.resolve('/srv/kyc-uploads');
const target = path.resolve(base, userSuppliedName);
if (!target.startsWith(base + path.sep)) throw new ForbiddenPath();
```

## SSRF (outbound request forgery)
High risk in fintech: webhook URL registration, callback testing, document fetch by URL, bank statement import.
- Allowlist schemes (`https` only) and, where possible, hosts.
- Resolve DNS yourself and reject private/reserved ranges: `127.0.0.0/8`, `10/8`, `172.16/12`, `192.168/16`, `169.254/16` (cloud metadata), `::1`, `fc00::/7`.
- Disable redirects, or re-validate the target after each hop (DNS rebinding).
- Set short timeouts, cap response size, and run outbound fetches from a restricted egress path.
- Never forward internal credentials on a user-specified request.

## XSS (relevant even for API-first systems)
- Escape by context (HTML body, attribute, JS, URL, CSS). Use the framework's auto-escaping; never `dangerouslySetInnerHTML`/`v-html`/`innerHTML` with user data.
- Sanitize rich text server-side with a vetted allowlist sanitizer.
- CSP with no `unsafe-inline`.
- Stored XSS commonly enters through: transaction notes, beneficiary names, support tickets, merchant display names, KYC fields — all of which are rendered in the admin console.

## Template, log and export injection
- Never build a template from user input (SSTI leads to RCE in most engines).
- Log injection: encode newlines/control characters in logged values, or use structured logging so values are fields, not text.
- **CSV/formula injection**: a cell starting with `=`, `+`, `-`, `@`, tab or CR executes in Excel. Prefix such values with `'` or quote defensively when exporting statements — a real risk when exporting user-supplied names and notes.

## Deserialization
- Never deserialize untrusted data into arbitrary types (Java native serialization, `pickle`, PHP `unserialize`, unsafe YAML loaders).
- Use JSON with a strict schema. If a binary format is required, use one without polymorphic type resolution.

## Common mistakes
- One `queryRaw` with template interpolation in an otherwise ORM-only codebase.
- Allowlisting the sort column but interpolating the direction.
- Believing prepared statements protect an interpolated `LIMIT`/`OFFSET`.
- `JSON.parse` of user input passed straight into a Mongo filter.
- Building a shell command for image/PDF processing on KYC uploads.
- Fetching a merchant-supplied webhook URL with no SSRF controls, reaching the cloud metadata endpoint.
- Sanitizing on input only, then rendering into a different context later.

## Review checklist
- [ ] All SQL parameterized; every raw fragment reviewed
- [ ] Identifiers and sort/direction from allowlists
- [ ] NoSQL inputs cast to primitives; no `$where`/`$expr` with input
- [ ] No shell command construction; paths resolved against a base
- [ ] SSRF controls on every outbound URL taken from input
- [ ] Output encoded per context; CSP in place
- [ ] CSV/statement exports neutralize formula characters
- [ ] No unsafe deserialization
- [ ] Structured logging prevents log injection
