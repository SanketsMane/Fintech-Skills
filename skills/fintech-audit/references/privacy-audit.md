# Privacy and PII Audit

## Purpose
Find where personal and financial data is over-collected, over-exposed, over-retained or leaked to third parties.

## Scope note
This audit assesses **engineering practice**, not legal compliance. Whether a specific obligation applies (DPDP, GDPR, CCPA, sectoral rules) is a determination for the organisation's compliance function. -> `compliance-considerations.md`

## 1. Data inventory
Build the map before judging:

| Data | Class | Stored where | Encrypted | Logged | Sent to third parties | Retention |
| --- | --- | --- | --- | --- | --- | --- |
| Name, email, phone | PII | users table | at rest only | ? | analytics? | ? |
| Date of birth | PII | users table | ? | ? | ? | ? |
| Government id | Restricted | kyc table | ? | ? | KYC vendor | ? |
| KYC documents | Restricted | object storage | ? | – | KYC vendor | ? |
| Bank account number | Restricted | beneficiaries | ? | ? | PSP | ? |
| Card PAN / token | Restricted | ? | ? | ? | PSP | ? |
| Device id, IP | PII | logs, sessions | – | yes | analytics | ? |

Gaps in this table are findings in themselves.

## 2. Prohibited and excessive storage
```bash
grep -rniE "cvv|cvc|card_?number|pan\b|full_?card" src/ migrations/
grep -rniE "aadhaar|ssn|passport|national_?id|tax_?id" src/ migrations/
```
- **CVV/CVC stored anywhere is CRITICAL.**
- Full PAN stored without entitlement/tokenization is CRITICAL.
- Is anything collected that the product does not use? Over-collection is a real finding.

## 3. Encryption and masking
- Is Restricted data encrypted at the field level, or protected only by disk encryption? (Disk encryption does not protect against SQL injection or a leaked backup credential.)
- Are keys in a KMS, versioned, rotatable?
- Are masked values stored/served by default, with full values behind a specific permission?
- Is there a blind index for searchable encrypted fields, using a separate key?

## 4. Logging and error reporting
```bash
grep -rniE "log.*(req\.body|user\b|password|otp|token|card|account_number|aadhaar|dob)" src/
grep -rniE "Sentry|Bugsnag|Rollbar|Crashlytics|captureException" src/ -A 5
```
- Does the error tracker receive request bodies, headers or user objects wholesale? (HIGH.)
- Is there a scrubbing configuration, and does it cover nested data?
- Do third-party HTTP clients log request bodies outside your redaction layer?

## 5. Third parties and SDKs
List every SDK and service that receives data: analytics, crash reporting, session replay, chat, attribution, ads, tag managers, A/B testing.
For each: what does it collect by default, is it on financial screens, and is masking configured?
- **Session replay on payment/KYC screens without masking is HIGH.**
- Analytics events carrying amounts, balances or identifiers is HIGH.
- Is there a data-processing agreement and a record of what is shared? (Note the gap; do not assess its legal sufficiency.)

## 6. Access control on data
- Do support and analytics roles see masked views, or raw tables?
- Is access to production data audited, time-boxed and justified?
- Can a developer query customer PII directly? Is that logged?
- Are database backups access-controlled and encrypted?

## 7. Retention and deletion
- Is there a defined retention period per data class, implemented as a job?
- Is deletion possible, and does it conflict with financial-record retention? How is that conflict resolved (anonymization of personal fields while keeping ledger records is the usual answer)?
- Does any purge job delete financial records? (A different finding — see `database-audit.md`.)
- Is there a subject-access/export path if the organisation needs one?

## 8. Non-production environments
- Is production data copied to staging, development or test? (HIGH — it is the most common serious privacy finding.)
- Are backups restored into environments with weaker access controls?
- Do developer machines hold customer data extracts?

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| CVV stored | CRITICAL |
| Full PAN stored without entitlement | CRITICAL |
| PII/credentials in logs or error tracker | HIGH |
| Production data in non-production environments | HIGH |
| Session replay capturing card/OTP/KYC fields | HIGH |
| KYC documents in public/guessable storage | CRITICAL |
| Restricted data unencrypted at field level | HIGH |
| Support tooling exposing full account/identity numbers | HIGH |
| Analytics receiving amounts and identifiers | HIGH |
| No retention policy implemented | MEDIUM |
| No access logging on customer data | MEDIUM |
| Over-collection of unused fields | MEDIUM |

## Rules
1. Report engineering facts; do not assert what a regulation requires. Frame as "no retention policy is implemented — confirm the applicable obligation with compliance."
2. Verify masking by reading the serialization layer, not by trusting a masking utility's existence.
3. Check every outbound path: API responses, exports, emails, SMS, webhooks to partners, and SDKs.
4. Include mobile and frontend — most third-party leakage happens client-side.
5. Sample real log output if you have access; grep alone under-reports.

## Common mistakes
- Asserting a specific legal requirement or penalty.
- Confirming "data is encrypted" from disk encryption alone.
- Missing the analytics SDK on the payment screen.
- Not checking non-production environments.
- Reporting a masking helper's existence as proof it is used.
- Overlooking exports and emails as disclosure channels.

## Checklist
- [ ] Data inventory built, with gaps recorded
- [ ] No prohibited data stored; over-collection identified
- [ ] Field-level encryption and key management assessed
- [ ] Masking verified at the serialization boundary
- [ ] Logs and error trackers sampled/configured for scrubbing
- [ ] Every third-party SDK enumerated with what it receives
- [ ] Internal access controls and access logging reviewed
- [ ] Retention/deletion implemented, with the financial-record conflict resolved
- [ ] Non-production environments checked for real customer data
- [ ] Findings framed as engineering gaps, not legal conclusions
