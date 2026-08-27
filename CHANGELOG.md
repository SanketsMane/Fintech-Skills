# Changelog

All notable changes to this repository are documented here.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Versioning follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html):

- **MAJOR** — a rule changes in a way that alters Claude's behaviour on existing work, or a skill is renamed or removed.
- **MINOR** — new references, templates or guidance.
- **PATCH** — corrections, clarifications, link and typo fixes.

---

## [1.0.0] — 2026-08-27

Initial release.

### Added

**`fintech-engineer`** — 61 references, 5 templates
- Risk classification (LOW / MEDIUM / HIGH / CRITICAL) gating the depth of analysis
- 20 hard rules covering money representation, atomicity, idempotency, concurrency, authorization, provider handling, audit trails and migrations
- Mandatory impact analysis and failure matrix for HIGH/CRITICAL changes
- Evidence discipline: `CONFIRMED` / `ASSUMED` / `UNKNOWN` labelling
- Explicit rejection of "it compiles" as verification
- Domain coverage: wallets, ledgers, balances, payments, payouts, refunds, reversals, settlement, reconciliation, commissions, cashback, KYC
- Templates: impact-analysis, decision-note, failure-matrix, test-plan, readiness-checklist

**`fintech-platform-uiux`** — 53 references, 3 templates
- Design authority on the user's behalf, with decisions stated rather than asked
- 14 hard rules, led by "a transaction never looks successful until it is successful"
- Token-based design system, semantic colour, fixed financial status vocabulary
- Full state coverage: loading, empty, no-results, error, partial, offline, restricted, processing, success, failure
- Screen patterns for wallet, transaction, payment, payout, settlement, KYC and auth
- Web, responsive, Android and iOS guidance; dark mode, motion, accessibility, localization
- Mandatory visual QA pass with honest reporting of what was not verified
- Templates: design-tokens, screen-spec, visual-qa-checklist

**`fintech-audit`** — 22 references, 1 template
- Read-only by default; maps architecture and money flow before judging
- Six-way finding classification separating confirmed bugs from missing protections
- Severity model with money-specific escalation rules, plus a risk-scoring model that weights detectability
- 26 audit categories from architecture through to production readiness
- Structured finding format with evidence, scenario, fix, tests and regression risk
- Compliance guidance that refuses to invent regulatory requirements
- Template: audit-report

**Repository**
- Installable five ways: personal symlink, project copy, git submodule, Claude Code plugin, or clone-into-skills-dir
- `scripts/install.sh` — install, copy or uninstall into a project or `~/.claude`
- `scripts/validate.sh` — structure, frontmatter YAML safety, description-budget, size, link and placeholder checks
- GitHub Actions workflow running the validator on every push and PR
- Six end-to-end worked examples
- `.claude-plugin/plugin.json` and `marketplace.json`

### Notes
- Verified against the Claude Code Agent Skills specification as of August 2026: `SKILL.md` frontmatter fields, the 1,536-character description budget, the under-500-line body guidance, and progressive disclosure via relative reference links.
- All 204 internal relative links validated.
- Framework-agnostic: no company, project, credential, URL or branding embedded anywhere.

---

## Unreleased

Nothing yet. Proposed changes go here before a release.
