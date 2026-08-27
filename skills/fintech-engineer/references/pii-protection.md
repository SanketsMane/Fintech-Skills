# PII Protection

## Purpose
Handle personal and financial data so that a breach, a log dump or an over-broad query cannot expose customers.

## Principles
- **The safest data is the data you never collected.** Minimize first; protect what remains.
- Data has a classification, and the classification determines the controls. Everything else follows from that.
- Assume every log, every error report, every analytics event and every support export is a potential disclosure.

## Classification

| Class | Examples | Controls |
| --- | --- | --- |
| **Public** | Merchant display name | None |
| **Internal** | Transaction ids, aggregate stats | Access control |
| **Confidential (PII)** | Name, email, phone, address, DOB, device id | Encryption in transit, access control, audit, retention limit |
| **Restricted (SPI)** | Government ids, KYC documents, bank account numbers, card data, biometrics | Field-level encryption, strict least privilege, access logging, masking, minimal retention |
| **Secret** | Passwords, keys, tokens, OTPs | Never stored in reversible form; never logged; vaulted |

## Rules

1. **Never log** passwords, OTPs, full tokens, secrets, full PAN, CVV, CVC, PIN, full government ids, or full bank account numbers. Enforce with a redaction layer, not with discipline. -> `logging.md`
2. **Never store CVV/CVC** after authorization — under any circumstance.
3. **Do not store PAN** unless you are entitled and certified to; use provider tokenization and store only a token plus last four digits and brand.
4. **Mask by default in every output**: `•••• 4321`, `9876•••••210`, `a***@example.com`. Full values require a specific permission and generate an access log entry.
5. **Field-level encryption for Restricted data**, with envelope encryption and key rotation. -> `encryption.md`
6. **Least privilege on queries**: support and analytics roles get masked views, not raw tables. Enforce with database views/column permissions where possible.
7. **Error trackers and analytics must be scrubbed**: never send request bodies, headers or user objects wholesale to Sentry/Datadog/Firebase.
8. **Retention limits per class**, with automated deletion or anonymization — subject to the financial-record retention obligations that override deletion. Resolve conflicts with compliance, do not decide alone.
9. **Deletion strategy**: for records that must be retained for accounting, anonymize the personal fields and keep the financial facts (ledger entries reference an account, not a name).
10. **Data flows out too**: exports, statements, emails, SMS, webhooks to partners and third-party SDKs are all disclosure surfaces. Review what each carries.
11. **Access to production data is audited**, time-boxed and justified. No ad-hoc `SELECT *` on customer tables.

## Implementation guidance

```ts
// Masking helpers used at the serialization boundary, not scattered in views
export const mask = {
  pan:     (v: string) => `•••• ${v.slice(-4)}`,
  account: (v: string) => `${v.slice(0, 2)}${'•'.repeat(Math.max(0, v.length - 6))}${v.slice(-4)}`,
  email:   (v: string) => { const [u, d] = v.split('@'); return `${u[0]}${'*'.repeat(Math.max(1, u.length - 1))}@${d}`; },
  phone:   (v: string) => `${'•'.repeat(Math.max(0, v.length - 4))}${v.slice(-4)}`,
};
```

Redaction at the logger, applied globally:
```ts
logger.addRedactor(['password','otp','token','authorization','cookie','pan','cvv','account_number','aadhaar','ssn','dob']);
```

Anonymization on account closure (keeping the ledger intact):
```sql
UPDATE users SET
  full_name = 'Deleted User', email = concat('deleted+', id, '@invalid'),
  phone = NULL, address_line1 = NULL, date_of_birth = NULL,
  anonymized_at = now()
WHERE id = $1;
-- ledger_entries and transactions keep account references; no personal fields exist there by design
```

## Third parties
Every SDK you embed (analytics, crash reporting, chat, ads, attribution) can exfiltrate PII. In a financial app:
- Audit what each SDK collects by default and disable what you do not need.
- Never pass identifiers, balances or transaction details into an analytics event payload.
- Screen-recording and session-replay tools must mask all financial fields — verify this, do not trust the default.

## Common mistakes
- `logger.info('payment request', req.body)` on a card or KYC endpoint.
- Full user object attached to an error report.
- A support console showing full bank account numbers to every agent.
- Analytics events carrying `amount`, `balance` and `email`.
- CSV export including columns nobody reviewed.
- PII in URL paths or query strings — captured in access logs, proxies and browser history.
- Test/staging databases seeded with a copy of production data.
- Deleting a user row and orphaning the ledger, or refusing deletion entirely without checking the obligation.
- Session replay capturing the OTP screen and the balance.

## Review checklist
- [ ] Data classified; controls match the class
- [ ] No prohibited data stored (CVV, unnecessary PAN, plaintext ids)
- [ ] Global log redaction covering headers, bodies and errors
- [ ] Masking applied at the serialization boundary by default
- [ ] Field-level encryption for Restricted data
- [ ] Support/analytics access to masked views only, with access logging
- [ ] Error trackers and analytics scrubbed; SDKs audited
- [ ] Retention and anonymization implemented per the policy given by compliance
- [ ] Exports, emails and partner webhooks reviewed for disclosure
- [ ] Non-production environments free of real customer data
