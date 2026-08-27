# Permission, Limit and Restriction States

## Purpose
Explain clearly when a user cannot do something because of verification level, account status, role or device permission — and show them the path forward.

## The states to design
| State | Cause | Message focus |
| --- | --- | --- |
| **Unverified** | KYC not started/incomplete | What verification unlocks. -> `kyc-ui.md` |
| **Limited** | Tier limits reached | The limit, usage, reset time, and how to raise it |
| **Under review** | Manual/risk review in progress | Expected duration, what still works |
| **Frozen** | Compliance/security hold | What is blocked, how to resolve, support reference |
| **Suspended / closed** | Account terminated | What happens to the balance, how to appeal |
| **Insufficient role** | RBAC in an admin/merchant console | Who can grant access |
| **Feature not available** | Region, plan, or rollout | Why, and whether it is coming |
| **Device permission denied** | Camera, notifications, biometrics | What is affected, how to enable |

## Rules

1. **Explain at the point of use**, not only in settings. A disabled "Withdraw" button must say why on tap.
2. **Never show a generic "not allowed".** State the specific reason and the specific remedy.
3. **Show progress toward the remedy** where it exists: "Verification submitted — usually reviewed within 15 minutes".
4. **Show the limit and the usage**, not just the failure: "₹48,750 of ₹50,000 daily limit used · resets at midnight IST".
5. **Do not disable without explanation.** A greyed control with no tooltip or message is a dead end. -> `buttons.md`
6. **Keep working features available.** A user awaiting KYC should still be able to view their balance and receive money if the product allows it.
7. **Frozen and suspended states must state what happens to the money** and give a support reference. This is the most anxious state a user can be in.
8. **Never reveal risk or fraud logic** in the explanation — say what the user can do, not what triggered the rule. -> `../../fintech-engineer/references/fraud-and-abuse.md`
9. **Role restrictions name the action and the required permission**, and say who can grant it.
10. **Device permission requests are primed in context** and denial is handled with a path to settings. -> `notifications.md`
11. **The server enforces every restriction** the UI shows. The UI state is convenience; the API is the control. -> `../../fintech-engineer/references/authorization.md`

## Patterns

**Limit reached**
```
  You've reached your daily transfer limit
  ₹48,750 of ₹50,000 used today · resets at 12:00 AM IST

  Verify your identity to raise your limit to ₹2,00,000.
  [ Verify identity ]   [ View limits ]
```

**Account frozen**
```
  🔒 Your account is on hold

  You can view your balance and transaction history. Sending and
  withdrawing money is paused while our team completes a review.

  Your balance of ₹12,450.00 is safe and unaffected.
  We'll email you as soon as the review is complete — usually within
  2 business days.

  Reference SUP-2231     [ Contact support ]
```

**Insufficient role**
```
  You don't have permission to approve payouts
  This action requires the Finance Approver role.
  Ask an account administrator to grant it.
  [ View your permissions ]
```

**Device permission denied**
```
  Camera access is needed to scan your document
  You can enable it in Settings → Privacy → Camera, or upload
  a photo from your gallery instead.
  [ Open settings ]   [ Upload instead ]
```
Always offer an alternative path where one exists.

## Common mistakes
- Disabled button with no explanation anywhere.
- "Unauthorized" as the entire message.
- Limits shown only after the user has entered an amount and pressed send.
- Frozen account with no reason, no reference and no timeline — the highest-anxiety, highest-complaint state.
- Revealing the fraud rule that caused the restriction.
- Blocking the entire app for an unverified user who could still browse and receive.
- Device permission requested at first launch, denied, with no recovery path.
- UI hides an action the API still permits (or worse, the reverse).
- No mention of what happens to the balance in a suspension.

## Review checklist
- [ ] Every restriction explained at the point of use with a specific reason
- [ ] Remedy offered, with progress shown where applicable
- [ ] Limits and usage displayed before entry, not after failure
- [ ] Frozen/suspended states state balance safety, timeline and a support reference
- [ ] No fraud/risk logic disclosed
- [ ] Role restrictions name the permission and who grants it
- [ ] Device permissions primed in context with alternatives on denial
- [ ] Non-restricted features remain usable
- [ ] Server enforcement matches every UI restriction
