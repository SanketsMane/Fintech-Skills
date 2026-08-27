# KYC / Onboarding UI

## Purpose
Get users verified with the fewest abandonments, while being honest about why the information is needed and what happens next.

## Principles
- KYC is where most fintech products lose the most users. Every unnecessary field costs conversion.
- Users are being asked for their identity documents by a company they barely know. Explain, do not just demand.
- Verification is asynchronous and sometimes fails. The waiting and failing states matter as much as the capture.

## Rules

1. **Explain why, once, upfront** — plainly and briefly. "To comply with regulations and keep your account secure, we need to verify your identity. This takes about 3 minutes."
2. **Show progress**: "Step 2 of 4" or a stepper. Unknown length causes abandonment.
3. **One decision per screen.** Do not put document upload, selfie and address on one page.
4. **Tell the user what to prepare** before they start (which documents, that they need good lighting).
5. **Capture guidance in-frame**: a document outline overlay, live feedback ("move closer", "reduce glare"), and an immediate quality check before upload — not a rejection five minutes later.
6. **Allow retake and review before submitting.** Show what will be sent.
7. **Support file upload as well as camera** — desktop users and users whose camera fails need a path.
8. **Save progress.** A user who drops out at step 3 resumes at step 3, not step 1.
9. **Verification states are explicit** and each has its own screen: submitted, under review (with an expected time), additional information needed, verified, rejected.
10. **Rejection tells the user what to do**, without exposing detection logic: "The document image was too blurry to read. Please upload a clearer photo." — never "risk score exceeded".
11. **Show what verification unlocks**: current limits vs limits after verification. This is the strongest motivator to complete.
12. **Never block the whole app** for verification when partial functionality is possible; gate specific actions and explain the gate at the point of use. -> `permission-states.md`

## Flow
```
Why we need this  →  Personal details  →  Document type  →  Capture  →
Review & submit   →  Under review      →  Verified / Action needed
```

## Screens

**Gate at point of use**
```
  🔒 Verify your identity to withdraw
  You can add and receive money now. To withdraw to a bank account,
  we need to verify your identity — it takes about 3 minutes.
  Current limit  ₹10,000        After verification  ₹1,00,000
  [ Verify now ]   [ Maybe later ]
```

**Under review**
```
  ⏳ We're verifying your documents
     This usually takes 10–15 minutes, and up to 24 hours at busy times.
     We'll notify you as soon as it's done. You can keep using your wallet
     with your current limits.
     Submitted 14 Mar, 09:21
  [ Done ]
```

**Action needed**
```
  ⚠ We need a clearer photo of your ID
     The text on your document wasn't readable. Please retake it in good
     lighting, with all four corners visible.
  [ Retake photo ]   [ Contact support ]
```

## Sensitive input handling
- Identity numbers masked as typed where the format allows; never logged, never in analytics.
- Documents uploaded directly to secure storage; never held in a public bucket or a shared cache. -> `../../fintech-engineer/references/kyc.md`
- Disable screen recording/session replay on KYC screens; mask them if the tool cannot be disabled.
- Say plainly what is stored and for how long, in language the user can read.

## Common mistakes
- Ten fields on one screen with no explanation.
- Camera capture with no framing guidance and no quality check, causing repeated rejections.
- No progress indicator, so the user has no idea how long is left.
- Losing all input when the user backgrounds the app to find their document.
- "Verification failed" with no reason and no next step.
- Blocking the entire app until KYC completes, when browsing and receiving could be allowed.
- Exposing the fraud rule that caused a rejection.
- No indication of how long review takes, driving support contacts.
- Session replay capturing the identity document.

## Review checklist
- [ ] Purpose explained upfront; documents needed listed before starting
- [ ] Stepper/progress visible; one decision per screen
- [ ] Capture guidance and immediate quality feedback
- [ ] Retake and pre-submit review available; upload alternative offered
- [ ] Progress saved and resumable
- [ ] All verification states designed, with expected timings
- [ ] Rejection messages actionable without revealing detection logic
- [ ] Limits before/after shown as motivation
- [ ] Gating at point of use rather than blocking the app
- [ ] Sensitive capture excluded from replay/analytics
