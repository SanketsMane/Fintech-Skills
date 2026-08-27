# Fraud and Abuse

## Purpose
Detect and constrain the ways users and attackers extract value from a financial platform: stolen instruments, promo farming, mule accounts, refund abuse and account takeover.

## Principles
- Fraud is a business problem with an engineering surface. Your job is to make abuse expensive, detectable and reversible — not to eliminate it.
- Every incentive you create will be farmed. Model the abuse case when you design the reward, not after launch.
- Prevention beats detection; detection beats discovering it in a monthly report.
- **Never invent regulatory AML obligations.** Build the signals and the reporting hooks; the thresholds and duties come from compliance. -> `../../fintech-audit/references/compliance-considerations.md`

## Rules

1. **Every limit is enforced server-side and atomically**: per transaction, per day, per month, per instrument, per KYC tier, per device.
2. **Velocity checks** on: transactions per hour, distinct beneficiaries per day, failed payment attempts, OTP requests, login locations, device changes.
3. **Cooling-off periods** on high-risk changes: new beneficiary before first large payout, payout account change, phone/email change, limit increase.
4. **Uniqueness constraints against farming**: one referral bonus per device+instrument+identity, not per account. Track device id, instrument fingerprint and KYC identity, and constrain in the database.
5. **Clawback must be possible**: every incentive credit is reversible with a linked reversal transaction. Design it in from the start. -> `cashback.md`
6. **Risk scoring at decision points** (signup, first payout, unusual amount) returning allow / challenge / review / block — with the outcome recorded for audit and tuning.
7. **Manual review queue** for anything the system flags but will not auto-block, with SLAs and an audit trail of decisions.
8. **Never expose the rules.** Error messages for a blocked action must not reveal thresholds or which signal fired.
9. **Log every risk decision** with the inputs, the score, the version of the rules, and the outcome — you cannot tune or defend what you did not record.
10. **Human overrides are privileged, logged, reason-captured and dual-controlled** above a threshold.

## Common attack patterns to design against

| Pattern | Mechanism | Countermeasures |
| --- | --- | --- |
| **Card testing** | Many small auths to find live cards | Strict attempt limits per card/IP/device, block after N failures, provider-side rules, no detailed decline reasons |
| **Refund abuse** | Buy, refund to a different instrument | Refund only to the original instrument; cap refund window and amount; track ratio per user |
| **Promo/cashback farming** | Many accounts, same person/device | Device + instrument + KYC identity fingerprinting; unique constraints; delayed credit; clawback |
| **Referral fraud** | Self-referral rings | Require a real qualifying transaction, delayed reward, graph analysis on device/instrument overlap |
| **Mule accounts** | Rapid in-and-out to launder | Velocity + pattern rules, holding periods, KYC tier gating, alerting |
| **Account takeover** | Credential stuffing → payout | MFA, device binding, step-up on payout, notification on security changes, cooling-off on new beneficiary |
| **Chargeback abuse** | Dispute after receiving goods/money | Evidence capture at transaction time (IP, device, 3DS result, timestamps), dispute workflow |
| **Insider abuse** | Support/admin credits or refunds | Least privilege, maker-checker, per-action limits, immutable audit log, anomaly alerts on admin actions |
| **Balance manipulation** | Race conditions, client-supplied amounts | Atomic updates, server-side amounts, constraints. -> `race-conditions.md` |
| **Reward on failed payment** | Cashback credited before settlement | Credit only on terminal success; reverse on refund/chargeback |

## Implementation guidance

```ts
type RiskDecision = { action: 'ALLOW' | 'CHALLENGE' | 'REVIEW' | 'BLOCK'; score: number; reasons: string[]; rulesVersion: string };

async function assessPayout(ctx: PayoutContext): Promise<RiskDecision> {
  const reasons: string[] = []; let score = 0;
  if (ctx.beneficiaryAgeMinutes < 60)                 { score += 30; reasons.push('NEW_BENEFICIARY'); }
  if (ctx.amountMinor > ctx.user.p95PayoutMinor * 3n) { score += 25; reasons.push('AMOUNT_ANOMALY'); }
  if (ctx.deviceIsNew)                                { score += 20; reasons.push('NEW_DEVICE'); }
  if (ctx.recentFailedLogins > 3)                     { score += 15; reasons.push('AUTH_PRESSURE'); }
  if (ctx.countryChangedSinceLastLogin)               { score += 20; reasons.push('GEO_JUMP'); }
  const action = score >= 70 ? 'BLOCK' : score >= 45 ? 'REVIEW' : score >= 25 ? 'CHALLENGE' : 'ALLOW';
  await recordRiskDecision(ctx, { action, score, reasons, rulesVersion: RULES_VERSION });
  return { action, score, reasons, rulesVersion: RULES_VERSION };
}
```
The user-facing message for BLOCK/REVIEW is generic ("We could not process this request right now — our team will contact you"), never "blocked: new beneficiary + geo jump".

## Common mistakes
- Client-side or UI-only limits.
- Crediting cashback immediately on payment initiation instead of on settlement.
- Deduplicating promos by email only — trivially bypassed.
- No clawback path, so fraud found later is unrecoverable.
- Detailed decline reasons that teach an attacker the rules.
- Fraud rules embedded across ten services with no versioning and no logging of decisions.
- Support staff with unlimited credit ability and no maker-checker.
- Treating a chargeback as a normal refund, losing the dispute evidence trail.

## Review checklist
- [ ] Limits enforced server-side and atomically at every tier
- [ ] Velocity and anomaly signals computed and recorded
- [ ] High-risk changes have cooling-off and step-up
- [ ] Incentives constrained by device/instrument/identity, not just account
- [ ] Clawback/reversal path exists for every credit
- [ ] Risk decisions logged with inputs, score, rules version, outcome
- [ ] User-facing messages reveal nothing about the rules
- [ ] Admin/support actions limited, logged and dual-controlled above threshold
- [ ] Review queue with SLA and decision audit trail
