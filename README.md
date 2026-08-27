# fintech-claude-skills

**An engineering standard for Claude Code, for teams that build with money.**

Three deep, modular [Agent Skills](https://code.claude.com/docs/en/skills) that change how Claude approaches financial software: it stops behaving like a CRUD developer and starts behaving like an engineer who has been paged at 3am because a wallet went negative.

```
skills/
├── fintech-engineer/        61 references — build it correctly
├── fintech-platform-uiux/   53 references — make it clear and trustworthy
└── fintech-audit/           22 references — find what is already wrong
```

Framework-agnostic. Works with Node/TypeScript, Java/Spring, Python, Go, PHP; React, Next.js, Vue, React Native, Flutter, Android, iOS; PostgreSQL, MySQL, MongoDB, Redis; REST, GraphQL, microservices or a monolith. The skills adapt to your project rather than imposing an architecture.

---

## The problem this solves

Out of the box, an AI assistant asked to "add wallet withdrawal" will write a plausible endpoint that reads a balance, subtracts an amount, calls a provider, and returns success. That code will:

- lose money under concurrency (two requests, one balance)
- double-pay on a retry (no idempotency)
- mark a timed-out payout as failed and release the funds (the outcome was unknown)
- credit a wallet with no ledger entry (drift nobody can explain)
- let another user's id through (no per-resource authorization)
- report "done" because it compiled

Every one of those is routine, and every one costs real money. These skills make Claude stop and handle them — proportionally, so a copy change stays a copy change.

## What changes

| Without | With |
| --- | --- |
| Reads one file, edits it | Discovers the flow, then writes an impact analysis |
| `balance -= amount` | Atomic conditional update + DB constraint + concurrency test |
| Retries on timeout | Models the unknown outcome; reconciles instead of guessing |
| "Tests pass" | Reports the command, the result, and what remains **unverified** |
| Invents provider behaviour | Labels claims `CONFIRMED` / `ASSUMED` / `UNKNOWN` |
| Green tick on a pending payout | Distinct processing state everywhere it appears |
| Finds "bugs" from a grep hit | Evidence-backed findings with severity, scenario and fix |
| Rewrites what it dislikes | Targeted, backward-compatible change; proposes larger surgery |

---

## The three skills

### 1. `fintech-engineer` — build it

Money movement, wallets, ledgers, transactions, payments, payouts, refunds, reversals, settlement, reconciliation, commissions, cashback, KYC. Plus the engineering that makes them safe: transaction integrity, idempotency, concurrency, authorization, provider and webhook handling, observability, testing, production readiness.

Its spine is a **risk classification** — LOW / MEDIUM / HIGH / CRITICAL — that decides how much analysis is mandatory. A copy change goes straight through; a balance change gets impact analysis, a failure matrix, an idempotency and concurrency design, and a rollback plan before a line is written.

<details><summary>61 references</summary>

`engineering-principles` · `project-discovery` · `architecture` · `impact-analysis` · `financial-domain` · `money-handling` · `transaction-integrity` · `idempotency` · `concurrency` · `race-conditions` · `database-integrity` · `api-design` · `api-security` · `authentication` · `authorization` · `session-security` · `secrets-management` · `encryption` · `input-validation` · `injection-prevention` · `rate-limiting` · `fraud-and-abuse` · `webhook-security` · `payment-integrations` · `wallet-systems` · `ledger-design` · `balance-integrity` · `settlement` · `refunds` · `reversals` · `reconciliation` · `commissions` · `cashback` · `kyc` · `pii-protection` · `audit-logs` · `observability` · `logging` · `monitoring` · `error-handling` · `retry-strategy` · `circuit-breakers` · `external-services` · `database-migrations` · `caching` · `queues` · `background-jobs` · `testing-strategy` · `unit-testing` · `integration-testing` · `e2e-testing` · `security-testing` · `regression-testing` · `production-readiness` · `deployment` · `incident-prevention` · `incident-response` · `dependency-security` · `code-review` · `refactoring` · `anti-patterns`
</details>

### 2. `fintech-platform-uiux` — make it clear

Dashboards, wallets, transaction lists, checkout, payouts, settlement reports, KYC and auth screens — for web and mobile. **It assumes you are not a designer** and makes professional decisions on your behalf, then states them.

Its spine is that a misread number is a financial incident: pending never looks like success, every balance is labelled, every fee is visible before commitment, every irreversible action gets a review step, and no status is conveyed by colour alone.

<details><summary>53 references</summary>

`design-philosophy` · `design-system` · `typography` · `color-system` · `spacing` · `layout` · `navigation` · `responsive-design` · `accessibility` · `fintech-trust` · `financial-data` · `dashboard` · `wallet-ui` · `transaction-ui` · `payment-ui` · `payout-ui` · `settlement-ui` · `kyc-ui` · `authentication-ui` · `forms` · `tables` · `filters` · `search` · `charts` · `cards` · `buttons` · `inputs` · `modals` · `drawers` · `bottom-sheets` · `notifications` · `toast` · `loading` · `skeletons` · `empty-states` · `error-states` · `success-states` · `confirmation` · `destructive-actions` · `offline` · `permission-states` · `mobile` · `android` · `ios` · `dark-mode` · `motion` · `micro-interactions` · `error-prevention` · `form-validation` · `localization` · `performance` · `visual-qa` · `anti-patterns`
</details>

### 3. `fintech-audit` — find what is wrong

Deliberately different behaviour: **read-only, evidence-driven, slow**. It maps the architecture and the money flow before judging anything, hunts the defects that actually cost money, and reports findings with severity, classification, an exploit or failure scenario, a fix, required tests and regression risk.

It refuses to report a suspicion as a confirmed bug, refuses to invent regulatory requirements, and states plainly what it could not access.

<details><summary>22 references</summary>

`audit-methodology` · `architecture-audit` · `security-audit` · `financial-logic-audit` · `api-audit` · `database-audit` · `transaction-audit` · `authentication-audit` · `authorization-audit` · `dependency-audit` · `frontend-audit` · `mobile-audit` · `ux-audit` · `performance-audit` · `testing-audit` · `observability-audit` · `deployment-audit` · `privacy-audit` · `compliance-considerations` · `severity-model` · `risk-scoring` · `audit-report-format`
</details>

---

## Installation

Pick one. All three skills should be installed **together** — they cross-reference each other as siblings.

### A. Personal — available in every project (simplest)

```bash
git clone https://github.com/<you>/fintech-claude-skills.git ~/dev/fintech-claude-skills
~/dev/fintech-claude-skills/scripts/install.sh --user
```

Symlinks the three skills into `~/.claude/skills/`. A `git pull` in the clone updates every project at once.

### B. Project — committed to the repo, shared with your team

```bash
cd /path/to/your-fintech-project
git clone https://github.com/<you>/fintech-claude-skills.git /tmp/fcs
/tmp/fcs/scripts/install.sh --copy --target .
git add .claude/skills && git commit -m "Add fintech engineering skills"
```

Copies into `.claude/skills/`, so everyone on the team — and cloud sessions on the repo — gets them automatically.

### C. Git submodule — shared and updatable

```bash
git submodule add https://github.com/<you>/fintech-claude-skills.git .claude/vendor/fintech-claude-skills
ln -s ../vendor/fintech-claude-skills/skills/fintech-engineer      .claude/skills/fintech-engineer
ln -s ../vendor/fintech-claude-skills/skills/fintech-platform-uiux .claude/skills/fintech-platform-uiux
ln -s ../vendor/fintech-claude-skills/skills/fintech-audit         .claude/skills/fintech-audit
```

### D. As a plugin

```bash
claude plugin marketplace add <you>/fintech-claude-skills
claude plugin install fintech-claude-skills@fintech-claude-skills
```

Skills are then invoked as `/fintech-claude-skills:fintech-engineer` (the bare name also works when unambiguous).

### E. Clone straight into your skills directory

```bash
git clone https://github.com/<you>/fintech-claude-skills.git ~/.claude/skills/fintech-claude-skills
```

The repo carries `.claude-plugin/plugin.json`, so Claude Code loads it as `fintech-claude-skills@skills-dir` with no install step.

### Verify

```bash
claude
> What skills are available?
> /fintech-engineer
```

---

## Usage

### Let Claude decide

The skill descriptions are written so Claude loads the right one from a normal request:

| You say | Claude loads |
| --- | --- |
| "Add a withdrawal endpoint" | `fintech-engineer` |
| "Why are users getting double cashback?" | `fintech-audit` → then `fintech-engineer` |
| "Build the transaction history screen" | `fintech-platform-uiux` (+ engineer for the contract) |
| "Integrate Razorpay payouts" | `fintech-engineer` |
| "Review this PR before I merge" | `fintech-audit` |
| "Is this ready for production?" | `fintech-audit` |
| "This dashboard looks generic" | `fintech-platform-uiux` |

### Or invoke explicitly

```
/fintech-engineer
/fintech-platform-uiux
/fintech-audit
```

### Example prompts

```
# Feature
Add wallet-to-wallet transfers with a daily limit. Use the fintech-engineer skill.

# Feature with UI
Build the payout flow end to end — API and screens. Use fintech-engineer and
fintech-platform-uiux.

# Integration
Integrate Stripe for cards alongside our existing Razorpay UPI flow.

# Investigation
Balances are drifting by small amounts. Find out why before changing anything.

# Change to money logic
Add a 1% withdrawal fee, min ₹5, max ₹50. Tell me everything this affects first.

# Review
Review this diff for financial and security defects.

# Audit
Audit this project before we go live. Focus on anything that could cost us money.

# UI quality
Our transaction list is hard to scan and pending payments look completed. Fix it.

# Readiness
Is the payout flow production ready? Give me a checklist with what's missing.
```

### Worked examples

Six end-to-end walkthroughs in [`examples/`](examples/):

- [`new-feature-workflow.md`](examples/new-feature-workflow.md) — a CRITICAL feature from prompt to readiness
- [`bug-fix-workflow.md`](examples/bug-fix-workflow.md) — diagnosing duplicate cashback without breaking more
- [`payment-integration.md`](examples/payment-integration.md) — adding a PSP, and the questions to answer first
- [`wallet-change.md`](examples/wallet-change.md) — why a two-line fee change touches twelve areas
- [`security-review.md`](examples/security-review.md) — reviewing a PR that adds support tooling
- [`full-project-audit.md`](examples/full-project-audit.md) — a complete audit report

---

## Recommended workflow

```
REQUIREMENT
   ↓  fintech-engineer  §3 risk class · §5 Phase 1
PROJECT DISCOVERY               references/project-discovery.md
   ↓
IMPACT ANALYSIS                 templates/impact-analysis.md      [HIGH/CRITICAL]
   ↓
SECURITY ANALYSIS               references/authorization.md, api-security.md
   ↓
FINANCIAL LOGIC                 references/money-handling.md, ledger-design.md
   ↓
UX DESIGN                       fintech-platform-uiux/templates/screen-spec.md
   ↓
ARCHITECTURE + DECISION NOTE    templates/decision-note.md        [CRITICAL]
   ↓
IMPLEMENTATION
   ↓
TESTING (and actually run it)   templates/test-plan.md
   ↓
SECURITY REVIEW                 fintech-audit principles
   ↓
REGRESSION REVIEW               references/regression-testing.md
   ↓
VISUAL QA                       uiux/templates/visual-qa-checklist.md
   ↓
PRODUCTION READINESS            templates/readiness-checklist.md
```

Depth scales with risk. LOW changes skip almost all of it — the skills are explicit that bureaucracy on trivial work is its own failure.

---

## How the skills work together

They are separate on purpose. The behaviour required to *build* and the behaviour required to *audit* are different, and blending them produces an assistant that is both slow to ship and shallow to review.

- **`fintech-engineer`** is productive: it discovers, designs, implements, tests.
- **`fintech-audit`** is paranoid: it maps, hypothesizes, verifies with evidence, and does not touch your files unless you ask.
- **`fintech-platform-uiux`** owns the pixels; `fintech-engineer` owns whether the number on them is right.

On a real feature you use two or three together. Each SKILL.md ends with a section telling Claude when to reach for the others.

---

## Repository layout

```
fintech-claude-skills/
├── README.md · LICENSE · CHANGELOG.md · CONTRIBUTING.md
├── .claude-plugin/
│   ├── plugin.json                 # installable as a Claude Code plugin
│   └── marketplace.json            # and as its own marketplace
├── skills/
│   ├── fintech-engineer/
│   │   ├── SKILL.md                # 223 lines — standing instructions + router
│   │   ├── references/             # 61 deep references, loaded on demand
│   │   └── templates/              # impact-analysis, decision-note, failure-matrix,
│   │                               #   test-plan, readiness-checklist
│   ├── fintech-platform-uiux/
│   │   ├── SKILL.md                # 176 lines
│   │   ├── references/             # 53 references
│   │   └── templates/              # design-tokens, screen-spec, visual-qa-checklist
│   └── fintech-audit/
│       ├── SKILL.md                # 163 lines
│       ├── references/             # 22 references
│       └── templates/              # audit-report
├── examples/                       # 6 end-to-end workflows
├── scripts/
│   ├── install.sh                  # install / uninstall into a project or ~/.claude
│   └── validate.sh                 # structure, frontmatter, link and size checks
└── .github/workflows/validate.yml  # CI
```

Each `SKILL.md` is a compact set of standing instructions plus a **reference router** — a table mapping "what you are working on" to the file to read. Claude loads only what the task needs, so 15,000 lines of guidance cost almost nothing until they are relevant.

---

## Updating

```bash
cd ~/dev/fintech-claude-skills   # or wherever you cloned it
git pull
```

Symlinked installs (A, C) pick the change up immediately — Claude Code watches skill directories and reloads within the session. Copied installs (B) need `install.sh --copy` again. Plugin installs use `claude plugin update`.

After updating, run the validator:

```bash
./scripts/validate.sh
```

---

## Versioning

Semantic versioning on the repository as a whole, tracked in [`CHANGELOG.md`](CHANGELOG.md) and `.claude-plugin/plugin.json`.

- **MAJOR** — a rule changes in a way that alters Claude's behaviour on existing work, or a skill is renamed or removed.
- **MINOR** — new references, new templates, new guidance.
- **PATCH** — corrections, clarifications, link fixes.

Pin to a tag if you need stability across a team: `git checkout v1.0.0`.

---

## Making it yours

This is intended as an internal engineering standard you keep improving. It contains no company, project, credential, URL or branding.

Good ways to extend it:

- **Add your conventions.** Create `skills/fintech-engineer/references/<your-topic>.md` and add a row to the router table in `SKILL.md`.
- **Encode your incidents.** Every production incident should become a rule in `anti-patterns.md` or `incident-prevention.md`. That is how the standard gets sharp.
- **Record your business rules separately.** Fee formulas, limits and KYC tiers belong in your project's `CLAUDE.md`, not here — the skills are deliberately generic and will ask you for them.
- **Tune the risk table.** Section 3 of `fintech-engineer/SKILL.md` is the highest-leverage thing to adjust for your product.

Run `./scripts/validate.sh` after any edit.

---

## Limitations — read this

**These skills make Claude more rigorous. They do not make it correct, and they do not make you compliant.**

- **No regulatory certification.** The skills explicitly refuse to invent RBI, PCI DSS, AML, KYC, GDPR or DPDP requirements. They flag where obligations may apply and assess the *engineering controls* those regimes typically depend on. Determining what actually applies to your entity is a job for your compliance function and your lawyers. See [`compliance-considerations.md`](skills/fintech-audit/references/compliance-considerations.md).
- **An audit is not a penetration test.** `fintech-audit` reads code. It does not test a running system, and it will say so in its scope section.
- **Claude can still be wrong.** The skills push it to label claims `CONFIRMED` / `ASSUMED` / `UNKNOWN` and to report what it did not verify — read those labels rather than skipping to the code.
- **A human reviews money code.** These skills raise the floor of what Claude produces and catches. They do not replace review, testing or your own judgement on anything that moves real funds.
- **Business rules must come from you.** Fee formulas, rounding beneficiaries, settlement timing, refund windows, limits and KYC tiers cannot be inferred from a codebase. The skills will ask; answer them.
- **Guidance, not a framework.** Nothing here executes. It shapes how Claude thinks about your code.

---

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md). In short: keep guidance concise and original, every reference file needs purpose / rules / common mistakes / a checklist, no placeholders, and `./scripts/validate.sh` must pass.

## License

[MIT](LICENSE).
