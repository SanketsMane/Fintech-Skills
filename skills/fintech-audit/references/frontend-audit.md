# Frontend Audit

## Purpose
Assess the web client for security exposure, financial display correctness and state-handling defects.

## 1. Security in the browser

**Secrets and configuration**
```bash
grep -rniE "(api[_-]?key|secret|token|password)\s*[:=]\s*['\"]" src/ public/ 2>/dev/null
grep -rniE "REACT_APP_|NEXT_PUBLIC_|VITE_" .env* src/ 2>/dev/null
```
Anything with a `PUBLIC`/`REACT_APP` prefix ships to the browser. A secret key there is CRITICAL.

**Token storage**
```bash
grep -rniE "localStorage|sessionStorage" src/ | grep -iE "token|jwt|auth|session"
```
High-value tokens in web storage are exfiltrated by any XSS. Cookie-based sessions with `HttpOnly` are the safer pattern.

**XSS**
```bash
grep -rniE "dangerouslySetInnerHTML|v-html|innerHTML|\.html\(" src/
```
Each hit needs a sanitizer, or user data must be proven absent.

**Client-side trust**
- Are there authorization decisions made only in the frontend? (Route guards are UX; check the API enforces them. -> `authorization-audit.md`)
- Are amounts, fees or totals computed client-side and sent to the server?
- Are feature flags or limits enforced only in the client?

**Third-party scripts**
Analytics, session replay, chat, tag managers on payment or KYC pages — each can read the DOM and form fields. Check what is masked. -> `privacy-audit.md`

**CSP and headers** — served, and without `unsafe-inline`?

## 2. Financial display correctness
This is where a frontend audit differs from a generic one.

- **Float math on money in the client?**
  ```bash
  grep -rniE "parseFloat|Number\(|toFixed|\* *100|/ *100" src/ | grep -iE "amount|balance|price|fee|total"
  ```
  Client-side float arithmetic on amounts is a HIGH finding — the displayed total can disagree with the server.
- Is currency always displayed, with correct precision per currency and correct locale grouping?
- Is `Intl.NumberFormat` used, or manual string building?
- Are amounts ever truncated or abbreviated where the user acts on them?
- Do displayed line items sum exactly to the displayed total?
- Are pending and processing states visually distinct from success **everywhere** they appear?
- Are raw backend status strings rendered?
- Are reference ids shown and copyable?

## 3. State and flow defects
- **Optimistic updates on money**: does the UI show a transaction as complete before the server confirms? (HIGH)
- **Double submit**: is the action disabled on press, and is the request idempotent? A UI-only guard is insufficient but its absence is still a finding.
- **Back after success**: does back return to an armed confirmation screen?
- **Stale data**: is a cached balance presented as current with no "as of"?
- **Error handling**: are provider errors or stack traces rendered to the user? Is there a fallback error boundary?
- **Loading**: infinite spinners with no timeout state?
- **Session expiry**: does it discard entered payment data?

## 4. Quality and accessibility
Covered in depth in `ux-audit.md`; from a code perspective check: focus management, labels, ARIA on custom controls, and keyboard operability of custom dropdowns and modals.

## 5. Build and delivery
- Source maps exposed in production? (Leaks source; MEDIUM.)
- Bundle size on the authenticated shell?
- Dependency scanning covering frontend packages? -> `dependency-audit.md`
- Subresource integrity on any external script (if CSP permits them at all)?

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Secret/private key in the client bundle | CRITICAL |
| Amount or fee computed client-side and trusted by the server | CRITICAL |
| XSS sink with user data and no sanitization | HIGH–CRITICAL |
| Auth token in `localStorage` on a high-value app | HIGH |
| Session replay capturing card/OTP/KYC fields | HIGH |
| Float money math in the client | HIGH |
| Success shown before server confirmation | HIGH |
| Provider error text rendered to users | MEDIUM |
| Back returns to an armed confirm screen | HIGH |
| Cached balance shown as current | MEDIUM |
| Source maps in production | MEDIUM |
| Missing CSP | MEDIUM |

## Rules
1. Check whether the server independently enforces anything the client enforces; report the client-side check as informational and the server gap as the finding.
2. Verify money formatting by reading the formatting utility, then checking whether components bypass it.
3. Look at every surface that renders a status, not just the main transaction list — secondary widgets are where "pending looks like success" hides.
4. Distinguish a genuine XSS sink from a sanitized one.

## Common mistakes
- Reporting "no authorization in the frontend" as a vulnerability — it belongs on the server; report the server gap.
- Missing an inline `toFixed` in a component that bypasses the shared formatter.
- Not checking secondary surfaces (widgets, notifications, receipts) for status treatment.
- Treating every `dangerouslySetInnerHTML` as XSS without checking the data source.

## Checklist
- [ ] No secrets in the bundle or public env vars
- [ ] Token storage assessed; XSS sinks reviewed
- [ ] Server-side enforcement confirmed for every client-side check
- [ ] Client-side money math identified
- [ ] Formatting utility used consistently; currency/precision/locale correct
- [ ] Pending vs success distinct on every surface
- [ ] Optimistic money updates, double-submit and back-navigation checked
- [ ] Error rendering free of internals; error boundary present
- [ ] Third-party scripts on sensitive pages audited
- [ ] Source maps, CSP and build configuration reviewed
