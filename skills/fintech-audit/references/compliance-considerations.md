# Compliance Considerations

## Purpose
Handle regulatory topics honestly: identify where obligations may apply and what engineering evidence exists, **without inventing requirements or claiming compliance**.

## The hard rule
> **This skill does not determine regulatory obligations and does not certify compliance.**
>
> Requirements depend on jurisdiction, licence type, entity structure, products offered, transaction volumes, partner agreements and current regulation — none of which are determinable from source code. Never state that a system "is PCI DSS compliant", "meets RBI requirements", "satisfies GDPR" or "violates AML rules".

What you **can** do:
- Note which regimes are **likely relevant** given what the code does, and flag them for the compliance function.
- Assess whether the **engineering controls** that such regimes typically depend on exist.
- Identify where the code makes a claim it cannot support.
- Ask the right questions.

## How to phrase findings

| Do not write | Write instead |
| --- | --- |
| "This violates PCI DSS 3.2." | "The application stores the CVV (`payments.cvv`, migration 014). Storing CVV after authorization is prohibited under card-scheme rules — confirm scope and obligations with your compliance function. Regardless of the regime, remove it." |
| "GDPR requires deletion within 30 days." | "No retention or deletion mechanism exists for personal data. Confirm the applicable retention obligations with compliance, then implement them as a scheduled job." |
| "This is RBI non-compliant." | "Card data appears to be stored locally rather than tokenized (`instruments.pan`). Local storage of card numbers is restricted in several jurisdictions including India. Confirm the requirement that applies to this entity." |
| "The system is AML compliant." | "Transaction monitoring rules exist (`risk/rules.ts`) and produce alerts. Whether their thresholds and reporting satisfy the applicable AML obligations is a determination for compliance." |

## Regimes that commonly matter — as prompts for questions, not as requirements

**Card data (PCI DSS and scheme rules)** — Applies if the system touches cardholder data. Engineering questions: is PAN stored at all, is CVV stored (never permissible after authorization), is tokenization used, is the payment form hosted by the provider, what is the CDE boundary, is scope minimized by design?

**Data protection (GDPR / UK GDPR / India DPDP / CCPA and others)** — Applies based on where users and the entity are. Engineering questions: is there a data inventory, a lawful-basis record, retention limits, deletion/anonymization capability, export capability, processor agreements, breach detection and notification capability?

**AML / CFT / KYC** — Applies to regulated financial activity. Engineering questions: are customer identification records retained and immutable, is transaction monitoring implemented and its decisions logged, are sanctions/PEP screening hooks present, can reports be produced, are thresholds configurable rather than hardcoded?

**Payment and licensing regimes (varies by country)** — e.g. rules on stored value, settlement timing, escrow/nodal accounts, customer fund segregation. Engineering questions: are customer funds represented separately from company funds in the ledger, is there an auditable trail for every movement, can balances be reconstructed as of any date?

**Financial reporting and record-keeping** — Engineering questions: are financial records immutable and retained, is there a complete audit trail with actor attribution, can the books be reconstructed and proven to balance?

**Open banking / data-sharing frameworks** — Engineering questions: consent recorded and revocable, scope enforced, access logged.

## Engineering controls that support most regimes
These are worth assessing regardless of which regime applies, because nearly every framework depends on them:

- [ ] Immutable, append-only ledger with a complete audit trail. -> `financial-logic-audit.md`
- [ ] Actor attribution on every financial and administrative action. -> `observability-audit.md`
- [ ] Customer identity records retained, with verification provenance. -> `../../fintech-engineer/references/kyc.md`
- [ ] Data inventory, classification, encryption and access control. -> `privacy-audit.md`
- [ ] Retention and deletion/anonymization mechanisms that respect financial-record obligations.
- [ ] Reconciliation with evidence retained.
- [ ] Segregation of customer funds represented in the ledger model.
- [ ] Ability to reconstruct any balance or report as of a historical date.
- [ ] Access logging for customer data.
- [ ] Breach detection capability and an incident process. -> `../../fintech-engineer/references/incident-response.md`
- [ ] Configurable (not hardcoded) thresholds, limits and rates, with versioning.

Report the state of these as engineering findings. They are actionable regardless of the legal analysis.

## Questions to raise with the user
When compliance topics arise, ask rather than assume:
1. Which jurisdictions do you operate in, and under what licence or partner arrangement?
2. Do you touch card data directly, or is it fully handled by the provider?
3. What retention obligations apply to financial records and to personal data?
4. Who determines KYC tiers, limits and monitoring thresholds?
5. Is there a compliance function reviewing these controls, and what evidence do they need from engineering?

Their answers change the engineering requirements materially. Proceeding without them means labelling every affected recommendation `ASSUMED`.

## Common mistakes
- Citing a specific clause or article number from memory. **Do not.**
- Declaring a system compliant or non-compliant.
- Inventing thresholds ("report transactions over X").
- Treating a regulation as a technical spec.
- Ignoring compliance topics entirely because they are uncertain — flag them, with the questions.
- Presenting an engineering best practice as a legal requirement.

## Checklist
- [ ] Regimes likely relevant identified as questions, not conclusions
- [ ] No specific legal requirement, clause or penalty asserted
- [ ] Findings framed as engineering gaps with a "confirm with compliance" note
- [ ] Supporting engineering controls assessed and reported
- [ ] Questions for the user surfaced explicitly
- [ ] No compliance certification implied anywhere in the report
