# Fintech Trust Signals

## Purpose
Design the details that make a user believe their money is safe — and avoid the details that quietly suggest it is not.

## Principles
- Trust is cumulative and fragile: earned in dozens of small consistencies, lost in one inconsistency.
- Transparency beats reassurance. Showing the fee builds more trust than saying "no hidden fees".
- Security theatre (badges, padlock graphics, "bank-grade encryption") does not build trust with users who have been phished. Real signals do.

## Signals that build trust

**Precision**
- Exact amounts, always. Never "~₹1,250" unless explicitly labelled as an estimate.
- Timestamps with timezone or unambiguous relative time.
- Reference ids on every transaction, visible and copyable.
- Balances that match the sum of the transaction list.

**Transparency**
- Fees, taxes and net shown before confirmation, itemized.
- Exchange rates shown with their timestamp and the exact converted amount.
- Expected completion time for anything asynchronous ("usually within 2 hours").
- Status history on a transaction: when it was created, processed, completed.

**Control**
- Ability to cancel while cancellation is genuinely possible — and a clear statement when it is not.
- Active sessions and devices visible and revocable.
- Notification preferences the user actually controls.
- Downloadable statements and receipts.

**Security cues that mean something**
- Masked sensitive data by default, revealed on deliberate action.
- Last login time and device on the account screen.
- Notification (in-app and out-of-band) on security-relevant changes.
- Step-up authentication before high-risk actions — visible friction in the right place reads as protection, not annoyance.
- Named, specific security actions ("We sent a code to the number ending 4321"), not vague reassurance.

**Support**
- A reference id in every error, with an obvious way to get help.
- A support path that does not require the user to reproduce the failure.
- Honest status communication during incidents.

## Masking rules
| Data | Display |
| --- | --- |
| Card number | `•••• 4321` |
| Bank account | `XXXXXX4321` or `HDFC ••••4321` |
| Government id | `••••••1234` |
| Phone | `•••••• 4321` |
| Email | `p•••••a@example.com` |
| Full value | Only on deliberate reveal, with a reason, and never in a screenshot-prone context |

Reveal should be a deliberate press, time-limited, and (for the most sensitive values) authenticated.

## Anti-trust signals — avoid entirely
- A success animation for a transaction that is still processing.
- A balance that changes on refresh with no explanation.
- "Something went wrong" on a money screen.
- Different names for the same status across screens.
- A confirm button that can be pressed twice.
- Amounts that do not add up (line items ≠ total).
- Fees revealed after commitment.
- Fake urgency, countdown timers, or pressure patterns anywhere near money.
- Marketing content interleaved with the transaction list.
- A padlock icon and "256-bit encryption" as the only security messaging.
- Support that is a chatbot with no escalation path.

## Handling uncertainty honestly
When the system does not know an outcome:
> **Processing** — We're confirming this transfer with your bank. This usually takes a few minutes. We'll notify you as soon as it's complete. Please don't retry — reference **TXN-8842-K**.

That paragraph does four things: states the state, sets an expectation, prevents a duplicate, and gives support a handle. It is worth more than any trust badge.

## Common mistakes
- Confetti on payment initiation.
- Rounding a balance for display, making it disagree with the statement.
- Hiding the fee in a tooltip.
- Marketing banners above the balance.
- Session that expires silently and loses the user's entered payment details.
- "Contact support" with no reference and no channel.
- Revealing the full account number in a shareable receipt.

## Review checklist
- [ ] Exact amounts, itemized fees, visible net, before commitment
- [ ] Status names and treatments consistent product-wide
- [ ] Reference id on every transaction and every error
- [ ] Sensitive data masked by default
- [ ] Security changes notified out-of-band
- [ ] Expected timing communicated for async operations
- [ ] No celebratory feedback before terminal success
- [ ] No pressure patterns, no fake urgency, no marketing in money surfaces
