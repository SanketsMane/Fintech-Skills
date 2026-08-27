# Dependency Audit

## Purpose
Assess third-party code as part of the attack surface, and report only what is genuinely relevant.

## What to gather
```bash
# inventory
cat package.json pom.xml build.gradle requirements.txt go.mod 2>/dev/null
# lockfile present and committed?
ls package-lock.json yarn.lock pnpm-lock.yaml poetry.lock Gemfile.lock 2>/dev/null
# known vulnerabilities
npm audit --omit=dev --json 2>/dev/null | head -50
pip-audit -r requirements.txt 2>/dev/null
mvn -q org.owasp:dependency-check-maven:check 2>/dev/null
# is scanning in CI?
grep -rniE "audit|snyk|dependabot|trivy|grype|dependency-check" .github/ .gitlab-ci.yml Jenkinsfile 2>/dev/null
```

## What to assess

**Hygiene**
- Lockfile committed? Deterministic install in CI and production (`npm ci`, not `npm install`)?
- Floating version ranges in production dependencies?
- Automated scanning in CI, and does it **fail the build** on critical findings?
- Dependabot/Renovate configured and actually merged, or a wall of ignored PRs?
- Base images pinned by digest? Images scanned?
- `postinstall` scripts from untrusted packages?
- Private registry configured to prevent dependency confusion?

**Vulnerabilities — with reachability**
For each CRITICAL/HIGH finding:
1. Is it a production or development dependency?
2. Is the vulnerable function/path actually used by this codebase?
3. What is the exploit precondition?
4. Is a patch available? Is upgrading breaking?

Report reachable findings with their severity; report unreachable ones grouped, at LOW/INFO, with the reasoning. **Do not paste the raw scanner output as an audit.**

**Risk profile**
- Dependencies that are unmaintained (no release in 2+ years) and on a money path.
- Cryptography, money-handling or auth libraries that are obscure or hand-rolled.
- Very large transitive trees for trivial functionality.
- Licences incompatible with the product's distribution model.
- Frontend/mobile dependencies — anything in the bundle can read the payment form.

**Supply chain**
- CI secrets scoped, and not exposed to fork PRs?
- Build artifacts promoted rather than rebuilt per environment?
- Package integrity verification available and used?
- SBOM generated per release?

## Severity guidance
| Finding | Typical severity |
| --- | --- |
| Reachable RCE/deserialization vulnerability in production dependency | CRITICAL |
| Reachable auth-bypass or crypto vulnerability | CRITICAL |
| Malicious/typosquatted package present | CRITICAL |
| Lockfile absent or not used in production installs | HIGH |
| No scanning in CI on a fintech codebase | HIGH |
| Unmaintained crypto/money library in use | HIGH |
| Reachable high-severity vulnerability with a patch available | HIGH |
| Unreachable vulnerability with a patch available | MEDIUM |
| Dev-only vulnerability | LOW–MEDIUM |
| Unpinned base image | MEDIUM |
| Licence conflict | MEDIUM (business, not security) |
| Large transitive tree | INFO |

## Rules
1. **Never fabricate CVE numbers or version details.** If you cannot run a scanner, say so and report only what you can verify from the manifests.
2. Always assess reachability before assigning severity.
3. Distinguish production from development dependencies.
4. Report the process gap (no scanning in CI) as its own finding — it is usually more valuable than any individual CVE.
5. Note which dependencies sit on the money path; those deserve stricter handling.

## Common mistakes
- Pasting `npm audit` output as the audit.
- Rating every CVE by its published score with no reachability analysis.
- Ignoring frontend and mobile dependencies that run on payment screens.
- Missing that the lockfile is not used in the production install command.
- Recommending "upgrade everything", which is not actionable.
- Inventing a CVE identifier or a fixed version.

## Checklist
- [ ] Manifests and lockfiles inventoried; install determinism verified
- [ ] Scanner run (or explicitly not run, with reason)
- [ ] Findings assessed for reachability and production/dev scope
- [ ] CI scanning presence and build-failing policy assessed
- [ ] Base images and container scanning checked
- [ ] Unmaintained or risky libraries on money paths identified
- [ ] Supply-chain controls (registry, integrity, SBOM, CI secrets) assessed
- [ ] Frontend/mobile dependencies included
- [ ] No fabricated CVE identifiers or versions
