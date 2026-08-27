# Authorization Audit

## Purpose
Find where a user can act on, or read, something that is not theirs. This is the highest-yield audit in any fintech codebase.

## The method

### 1. Enumerate every endpoint that accepts an identifier
Routes with `:id`, body fields ending in `Id`, query filters, GraphQL node lookups, export endpoints, webhook callbacks with references.

### 2. For each, answer four questions
1. Where does the **subject** come from — the authenticated principal, or the request?
2. Is the **object** scoped to the subject in the query, or loaded then checked (or not checked)?
3. Are **nested objects** authorized too?
4. Is there an **alternative path** to the same data (admin route, job, export, GraphQL resolver, internal API) with weaker checks?

### 3. Build the matrix
| Endpoint | Owner | Other user | Other tenant | Unauth | Support | Admin | Verdict |
| --- | --- | --- | --- | --- | --- | --- | --- |
| GET /transactions/:id | 200 | **200** ← finding | 200 | 401 | 200 | 200 | CRITICAL |

Fill it from the code. An empty cell means unverified — say so.

## Evidence patterns

**Subject taken from the request (CRITICAL when it reaches a money path)**
```bash
grep -rniE "req\.(body|query|params)\.(user_?id|account_?id|wallet_?id|merchant_?id|tenant_?id)" src/
```

**Unscoped object load**
```bash
grep -rniE "findById\(|findOne\(\{\s*id|findByPk\(|getById\(|where:\s*\{\s*id:" src/
```
For each hit, check whether the principal is part of the query or an explicit check follows.

**Role check without ownership check**
```bash
grep -rniE "role\s*===|hasRole|isAdmin|requireRole|@Roles" src/ -A 8
```
A role check followed by a bare `findById` is the classic pattern.

**List endpoints**
```bash
grep -rniE "findAll|findMany|\.find\(\)|SELECT \* FROM" src/
```
Any list not filtered by principal/tenant is a finding.

**GraphQL nested resolvers**
```bash
grep -rniE "resolve|@ResolveField|fieldResolver" src/ -A 6
```
Root authorized, nested not — very common.

**Multi-tenancy**
```bash
grep -rniE "tenant_?id|organization_?id|merchant_?id" src/ | grep -icE "where|filter"
```
Compare that count to the total query count. A large gap means tenant scoping depends on developer discipline.

## What to check beyond CRUD
- **Admin endpoints**: are they authenticated separately, permission-checked, logged, limited, and network-restricted?
- **Support impersonation**: can support act as a user? Is it scoped, logged, time-boxed and visible to the user?
- **Separation of duties**: can the creator of a payout approve it?
- **State-based authorization**: is a frozen account still able to transact? Is a revoked role honoured mid-session?
- **Field-level**: who can see a full bank account number, a KYC document, another user's PII?
- **Export/report endpoints**: do aggregate or CSV endpoints leak cross-tenant rows?
- **Webhooks and internal APIs**: are service-to-service calls authenticated, or trusted by network position alone?

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Cross-user access to financial records | CRITICAL |
| Cross-tenant data access | CRITICAL |
| Client-supplied subject id honoured on a money endpoint | CRITICAL |
| Admin endpoint with no permission check | CRITICAL |
| Privilege escalation via mass assignment on `role` | CRITICAL |
| List/export endpoint unscoped | CRITICAL |
| Nested GraphQL field unauthorized | HIGH–CRITICAL |
| No separation of duties on payout approval | HIGH |
| Revoked permission honoured only at next login | HIGH |
| Support impersonation unlogged | HIGH |
| 403 vs 404 inconsistency enabling enumeration | MEDIUM |

## Rules
1. Check the data layer, not just the route. A guard on one route does not protect the repository from a second caller.
2. Follow every alternative path to the same data.
3. Verify with code, not by assumption — a scoped query may exist in a base repository class.
4. Report the matrix, not just individual findings; the gaps are the point.
5. If ownership is checked in application code after loading, note it as weaker than a scoped query but not necessarily a finding.

## Common mistakes
- Testing one endpoint and generalizing.
- Missing the admin or internal API that exposes the same data.
- Assuming a middleware chain applies to routes registered before it.
- Reporting a finding without checking whether a base class scopes the query.
- Ignoring exports and reports, which frequently bypass the ORM entirely.

## Checklist
- [ ] Every id-accepting endpoint enumerated
- [ ] Subject source verified for each (principal vs request)
- [ ] Object scoping verified in the query, not just in code comments
- [ ] Nested/related objects and GraphQL resolvers checked
- [ ] List, export and report endpoints scoped
- [ ] Admin and internal surfaces authenticated, permissioned and logged
- [ ] Separation of duties on money release
- [ ] Revocation and account-status honoured mid-session
- [ ] Authorization matrix produced with gaps marked unverified
