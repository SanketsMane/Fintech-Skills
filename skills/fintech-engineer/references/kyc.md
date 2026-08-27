# KYC and Onboarding

## Purpose
Collect, verify and store identity information correctly, gate capabilities on verification level, and handle sensitive documents safely.

## Principles
- **KYC requirements are legal requirements you must obtain, not infer.** Which documents, which checks, which thresholds and which retention periods apply are determined by jurisdiction and by your compliance team. Build the mechanism; never invent the policy. -> `../../fintech-audit/references/compliance-considerations.md`
- KYC data is the most sensitive data in the system. Minimize, encrypt, restrict, and log every access.
- Verification is a state, not a boolean, and it expires.

## Rules

1. **Model verification as tiers with explicit capabilities**, enforced server-side on every gated action:

| Tier | Typically enables | Enforced where |
| --- | --- | --- |
| 0 – Unverified | Browse, receive nothing | Every money endpoint |
| 1 – Basic (phone/email verified) | Small balance, low limits | Limit checks in the transaction |
| 2 – Verified (identity documents) | Standard limits, payouts | Payout and limit checks |
| 3 – Enhanced (address/source of funds) | High limits, business features | High-value paths, dual control |

2. **Gate at the data layer, not the UI.** The API must reject a tier-2 action from a tier-1 account regardless of what the client sends.
3. **KYC state machine**: `NOT_STARTED → SUBMITTED → UNDER_REVIEW → VERIFIED | REJECTED | EXPIRED | RESUBMIT_REQUIRED`. Guarded transitions; store who/what decided and why.
4. **Store documents in private object storage**, never in the database as blobs, never in a public bucket, never behind a guessable URL. Access via short-lived signed URLs, authorized per request.
5. **Encrypt identity numbers at rest** and store a masked version for display. Never log them. Never include them in analytics events. -> `encryption.md`, `pii-protection.md`
6. **Validate uploads by content**, cap size, strip EXIF/location metadata, generate new filenames, and never serve them from the application origin.
7. **Verification results are stored with provenance**: which vendor, which reference, when, what score/decision, and the raw response (encrypted/redacted) for dispute.
8. **Re-verification and expiry**: documents expire; the system must know and re-gate capabilities when they do.
9. **Rejections have reason codes** and a defined re-submission path; the user-facing message must be helpful without revealing detection logic.
10. **Every access to KYC data is logged** with actor, purpose and record — and is reviewable. -> `audit-logs.md`
11. **Retention and deletion follow the policy you were given**, which usually conflicts with a naive "delete on request" implementation. Resolve with compliance; do not decide unilaterally.

## Vendor integration
- Wrap the vendor behind your own interface; store their reference and decision, not their DTO shape.
- Vendor calls are external services: timeouts, retries only when idempotent, circuit breaking, and an explicit `UNKNOWN` state. -> `external-services.md`
- Webhook callbacks from a KYC vendor follow all webhook rules — signature, dedupe, ordering. -> `webhook-security.md`
- Never auto-approve on a vendor timeout. Fail closed.

## Common mistakes
- KYC tier checked in the frontend only; the API accepts anything.
- Documents in a public S3 bucket or served from `/uploads/` with a sequential filename.
- Identity numbers stored in plaintext, or logged in a request log.
- Tier upgraded on submission rather than on verification.
- No expiry handling: a document that lapsed years ago still grants tier 3.
- Vendor timeout treated as approval.
- Reject reasons exposing fraud-detection logic to the applicant.
- Manual approval endpoints with no logging, no reason and no dual control.
- Deleting KYC records on account deletion in violation of a retention obligation — or refusing all deletion in violation of a data-protection obligation. Both are compliance decisions.
- Sharing KYC data with analytics or error-tracking tools by including the whole request body in an exception report.

## Review checklist
- [ ] Tiers defined with explicit capabilities, enforced server-side at the data layer
- [ ] Guarded state machine with decision provenance
- [ ] Documents in private storage, signed short-lived access, per-request authorization
- [ ] Content-based upload validation, size caps, metadata stripped
- [ ] Identity numbers encrypted; masked values for display; never logged
- [ ] Vendor wrapped, timeouts handled, fail closed on unknown
- [ ] Expiry and re-verification implemented
- [ ] Rejection reasons coded, user message safe
- [ ] Every access logged and reviewable
- [ ] Retention/deletion policy obtained from compliance and implemented as specified
