# Dependency Security

## Purpose
Keep third-party code from becoming the way your financial system is compromised.

## Principles
- Your dependency tree is your attack surface. A payment service with 1,200 transitive packages has 1,200 opportunities.
- A dependency runs with your full privileges: your database credentials, your provider keys, your customer data.
- Adding a dependency is a permanent commitment. Choose deliberately.

## Rules

1. **Lockfiles committed and installs deterministic** (`npm ci`, `yarn --frozen-lockfile`, `pip install -r requirements.txt` with hashes, Maven/Gradle with locked versions). No floating versions in production builds.
2. **Automated vulnerability scanning in CI**, failing the build on CRITICAL and HIGH in production dependencies. Triage with an expiring, documented exception rather than an indefinite ignore.
3. **Evaluate before adding**: is it maintained, how many transitive dependencies, what is the licence, how many downloads, when was the last release, how many open critical issues, could you write it in 30 lines instead.
4. **Pin base images by digest** and rebuild regularly; scan images as well as packages.
5. **No `postinstall` scripts from untrusted packages**; consider `--ignore-scripts` with an allowlist in CI.
6. **Watch for typosquatting and dependency confusion**: verify package names precisely; configure private registries so internal package names cannot be hijacked by a public package of the same name.
7. **Update regularly and in small batches.** A dependency six major versions behind cannot be patched quickly when a critical CVE lands.
8. **Financial and cryptographic libraries deserve extra scrutiny** — prefer platform primitives and widely audited libraries over convenient wrappers.
9. **Know your SBOM.** Generate it, store it per release, so "are we affected by X?" is answerable in minutes.
10. **Frontend and mobile dependencies count too** — anything in the bundle can exfiltrate session tokens and form input from a payment page.

## Triage of a reported vulnerability
1. Is the vulnerable code path actually reachable from our usage?
2. Is it a production or a development dependency?
3. What is the exploit precondition (attacker-controlled input, network position, local access)?
4. Is a patched version available? Is it a breaking change?
5. If no patch: can it be mitigated (configuration, removal of the feature, a wrapper)?
6. Record the decision with a date and an owner. Re-evaluate on a schedule.

Do not blanket-ignore development-only findings — the build pipeline has credentials too.

## Practical commands
```bash
npm audit --omit=dev --audit-level=high
npm ci --ignore-scripts
mvn org.owasp:dependency-check-maven:check
pip-audit -r requirements.txt
docker scout cves <image>
syft <image> -o spdx-json > sbom.json     # generate an SBOM per release
```

## Supply-chain hardening
- CI runs with least privilege; secrets scoped per job and not exposed to fork PRs.
- Build artifacts are immutable and promoted, not rebuilt per environment.
- Verify package integrity where the ecosystem supports it (npm provenance, sigstore).
- Restrict who can publish internal packages; require review for dependency additions.
- Egress restrictions on build agents so a malicious install script cannot exfiltrate freely.

## Common mistakes
- `npm audit` run manually every few months, never in CI.
- Findings ignored permanently with no expiry and no owner.
- Lockfile not committed, so production installs a different tree than CI tested.
- Adding a 300-dependency package to format a date.
- Base image pinned by tag (`:latest`, `:18`) and silently changing under you.
- Frontend dependencies unscanned while they run on the payment page.
- Internal package names resolvable from the public registry (dependency confusion).
- Blocking upgrades for years, then facing an unpatchable critical CVE.

## Review checklist
- [ ] Lockfiles committed; deterministic installs in CI and production
- [ ] Scanning in CI with a build-failing policy and expiring exceptions
- [ ] New dependencies justified and reviewed
- [ ] Images pinned by digest and scanned; rebuilt on a schedule
- [ ] Install scripts controlled
- [ ] Private registry configured against dependency confusion
- [ ] SBOM generated and retained per release
- [ ] Frontend and mobile dependencies included in scanning
- [ ] Regular small upgrade cadence
