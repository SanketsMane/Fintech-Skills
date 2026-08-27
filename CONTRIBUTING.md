# Contributing

This repository is an engineering standard. It gets better when real production experience is written into it — particularly the mistakes.

## The bar

Every reference file must contain:

1. **Purpose** — what this file is for, in two or three lines
2. **Principles** — the reasoning behind the rules
3. **Rules** — numbered, specific, testable
4. **Common mistakes** — what actually goes wrong, phrased concretely
5. **Implementation guidance** — code or schema where it clarifies
6. **Review checklist** — checkboxes someone can run down

**No placeholders.** A file with a heading and "TODO" is worse than no file: Claude will load it and get nothing.

## Writing style

- **Concise but deep.** Every line costs context when the file is loaded. Say the thing; do not narrate around it.
- **Original guidance, not copied documentation.** Link to vendor docs rather than reproducing them; they change and you will be wrong later.
- **Specific over general.** "Use an atomic conditional update with a `WHERE balance >= :amount` guard and check the affected row count" beats "handle concurrency carefully".
- **Framework-agnostic in the rule, concrete in the example.** State the principle so it applies to any stack, then show it in one or two.
- **Real failure modes.** "Common mistakes" should read like an incident review, not a style guide.
- **Cross-reference with relative paths**: `-> \`money-handling.md\`` within a skill, `-> \`../../fintech-engineer/references/idempotency.md\`` across skills from a `references/` directory.
- **No company, project, credential, URL or branding.** The repository must stay reusable.

## What makes a great contribution

In rough order of value:

1. **An incident turned into a rule.** Something that cost money in production, distilled into a rule and a "common mistake" entry. This is the highest-value contribution there is.
2. **A missing failure mode** in an existing reference.
3. **A sharper hard rule** in a `SKILL.md` — these are the highest-leverage lines in the repository, so changes here need a strong justification.
4. **A new reference file** for a domain the skills do not cover, plus its row in the router table.
5. **Corrections.** If a rule is wrong or outdated, say so with evidence.

## What to avoid

- Framework or architecture preferences presented as rules ("use microservices", "use this ORM").
- Guidance that only applies to one company's setup.
- Restating something an existing reference already covers — extend that file instead.
- Regulatory or legal assertions. The skills deliberately refuse to state what a regulation requires. See `skills/fintech-audit/references/compliance-considerations.md`.
- Enormous `SKILL.md` bodies. Detail belongs in `references/`; the body stays under 500 lines and holds standing instructions plus the router.

## Process

```bash
git clone https://github.com/<you>/fintech-claude-skills.git
cd fintech-claude-skills
# make your change
./scripts/validate.sh          # must pass with zero errors
```

The validator checks: skill structure, frontmatter presence, the 1,536-character description budget, `SKILL.md` size, every relative link, placeholder markers, required guidance sections, and manifest JSON validity. CI runs the same script.

Then:

1. Branch: `git checkout -b add-dispute-handling-reference`
2. Commit with a message that says what changed and why
3. Open a PR describing: what problem this addresses, whether it changes Claude's behaviour on existing work, and which version bump it implies
4. Add an entry under `## Unreleased` in `CHANGELOG.md`

## Adding a new reference file

```bash
# 1. create it
touch skills/fintech-engineer/references/disputes.md

# 2. write it to the bar above

# 3. add a router row in SKILL.md §9
#    | Chargeback and dispute lifecycle | `references/disputes.md` |

# 4. cross-link from related files
#    in reversals.md:  -> `disputes.md`

# 5. validate
./scripts/validate.sh
```

A reference file that is not in the router will rarely be read. The router row matters as much as the file.

## Changing a hard rule

The numbered rules in each `SKILL.md` shape behaviour on every task. Changing one is a MAJOR version change. In the PR, state:

- The rule as it is, and as you propose it
- A concrete case where the current rule produces the wrong outcome
- What behaviour changes as a result
- Whether any reference file now contradicts the new rule

## Testing a change

Skills are prompts; the only real test is behaviour. Before proposing a rule change:

1. Install your branch (`./scripts/install.sh --user`)
2. Run a realistic prompt against a real or sample fintech codebase
3. Check whether Claude actually behaves differently, and whether the difference is an improvement
4. Include what you observed in the PR

Guidance that reads well but changes nothing is not worth its context cost.

## Code of conduct

Be direct about technical disagreement and decent to people. Financial engineering rewards precision; assume a colleague who disagrees has a reason, and ask for it.
