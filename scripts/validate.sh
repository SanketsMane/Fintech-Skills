#!/usr/bin/env bash
# Validate the structure and internal links of the skills repository.
# Usage: ./scripts/validate.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ERRORS=0
WARNINGS=0
err()  { printf '  \033[31mFAIL\033[0m %s\n' "$1"; ERRORS=$((ERRORS+1)); }
warn() { printf '  \033[33mWARN\033[0m %s\n' "$1"; WARNINGS=$((WARNINGS+1)); }
ok()   { printf '  \033[32m ok \033[0m %s\n' "$1"; }

echo "==> Validating fintech-claude-skills at $ROOT"
echo

# ---------------------------------------------------------------- structure
echo "1. Skill structure"
SKILLS=(fintech-engineer fintech-platform-uiux fintech-audit)
for s in "${SKILLS[@]}"; do
  if [[ -f "skills/$s/SKILL.md" ]]; then ok "skills/$s/SKILL.md"; else err "missing skills/$s/SKILL.md"; fi
  if [[ -d "skills/$s/references" ]]; then ok "skills/$s/references/"; else err "missing skills/$s/references/"; fi
done
echo

# ---------------------------------------------------------------- frontmatter
echo "2. SKILL.md frontmatter"
for s in "${SKILLS[@]}"; do
  f="skills/$s/SKILL.md"
  [[ -f "$f" ]] || continue
  if [[ "$(head -1 "$f")" != "---" ]]; then err "$f: does not start with '---'"; continue; fi
  fm_end=$(awk 'NR>1 && /^---[[:space:]]*$/ {print NR; exit}' "$f")
  if [[ -z "$fm_end" ]]; then err "$f: unterminated frontmatter"; continue; fi
  fm=$(sed -n "2,$((fm_end-1))p" "$f")

  grep -q '^name:' <<<"$fm"        && ok "$f: name"        || warn "$f: no 'name' (directory name is used)"
  grep -q '^description:' <<<"$fm" && ok "$f: description" || err  "$f: no 'description' - Claude cannot auto-invoke this skill"

  # description + when_to_use are truncated at 1536 chars in the skill listing
  desc=$(sed -n 's/^description:[[:space:]]*//p' <<<"$fm")
  wtu=$(sed -n 's/^when_to_use:[[:space:]]*//p' <<<"$fm")
  len=$(( ${#desc} + ${#wtu} ))
  if (( len > 1536 )); then err "$f: description + when_to_use is $len chars (listing cap is 1536)"
  else ok "$f: description budget ${len}/1536"; fi

  # an unquoted scalar containing ': ' makes the YAML unparseable - Claude Code then
  # loads the body with EMPTY metadata, so auto-invocation silently stops working
  while IFS= read -r line; do
    key="${line%%:*}"
    val="${line#*: }"
    case "$val" in
      \"*|\'*) continue ;;
    esac
    if printf '%s' "$val" | grep -qE ':[[:space:]]'; then
      err "$f: frontmatter key '$key' has an unquoted value containing ': ' - YAML will not parse"
    fi
  done < <(grep -E '^[A-Za-z_][A-Za-z0-9_-]*:[[:space:]]' <<<"$fm")

  # a tab anywhere in frontmatter is a YAML parse error
  if printf '%s' "$fm" | grep -qP '\t' 2>/dev/null; then err "$f: frontmatter contains a TAB character"; fi

  # name must match the directory, otherwise the display label and command diverge
  nm=$(sed -n 's/^name:[[:space:]]*//p' <<<"$fm")
  if [[ -n "$nm" && "$nm" != "$s" ]]; then warn "$f: name '$nm' != directory '$s'"; fi
done
echo

# ---------------------------------------------------------------- body size
echo "3. SKILL.md size (guidance: under 500 lines)"
for s in "${SKILLS[@]}"; do
  f="skills/$s/SKILL.md"
  [[ -f "$f" ]] || continue
  n=$(wc -l < "$f" | tr -d ' ')
  if (( n > 500 )); then warn "$f: $n lines - move detail into references/"; else ok "$f: $n lines"; fi
done
echo

# ---------------------------------------------------------------- links
echo "4. Internal markdown links"
BROKEN=0
CHECKED=0
TMPF="$(mktemp)"
trap 'rm -f "$TMPF"' EXIT
while IFS= read -r f; do
  dir=$(dirname "$f")
  # markdown links plus backtick-quoted relative paths ending in .md
  while IFS= read -r target; do
    [[ -z "$target" ]] && continue
    case "$target" in http*|mailto:*|'#'*) continue ;; esac
    t="${target%%#*}"
    [[ -z "$t" ]] && continue
    CHECKED=$((CHECKED+1))
    if [[ ! -e "$dir/$t" ]]; then err "$f -> $t"; BROKEN=$((BROKEN+1)); fi
  done < <(
    # strip fenced code blocks first - they contain code that looks like links
    awk 'BEGIN{inb=0} /^[[:space:]]*```/{inb=!inb; next} !inb{print}' "$f" > "$TMPF"
    { grep -oE '\]\([^)]+\)' "$TMPF" | sed -E 's/^\]\(//; s/\)$//'
      grep -oE '`(\.\.?/)[^`]+\.md`' "$TMPF" | tr -d '`'
      grep -oE '`(references|templates)/[^`]+\.md`' "$TMPF" | tr -d '`'
    } | sort -u
  )
done < <(find . -name '*.md' -not -path './node_modules/*')
(( BROKEN == 0 )) && ok "$CHECKED relative links resolve"
echo

# ---------------------------------------------------------------- placeholders
echo "5. Placeholder / empty-file check"
while IFS= read -r f; do
  n=$(wc -l < "$f" | tr -d ' ')
  if (( n < 15 )); then warn "$f: only $n lines - is it complete?"; fi
done < <(find skills -name '*.md')
grep -rniE '^[[:space:]]*(TODO|TBD|FIXME|coming soon|placeholder)[[:space:]]*$' skills/ >/dev/null 2>&1 \
  && err "placeholder markers found in skills/" || ok "no placeholder markers"
echo

# ---------------------------------------------------------------- required sections
echo "6. Reference files contain guidance sections"
MISSING_SECTIONS=0
while IFS= read -r f; do
  if ! grep -qiE '^##+ .*(purpose|rules|principles)' "$f"; then
    warn "$f: no Purpose/Principles/Rules heading"; MISSING_SECTIONS=$((MISSING_SECTIONS+1))
  fi
done < <(find skills -path '*/references/*.md')
(( MISSING_SECTIONS == 0 )) && ok "all reference files have guidance sections"
echo

# ---------------------------------------------------------------- plugin manifest
echo "7. Plugin manifests"
if [[ -f .claude-plugin/plugin.json ]]; then
  if command -v python3 >/dev/null 2>&1; then
    python3 -c "import json,sys; json.load(open('.claude-plugin/plugin.json'))" 2>/dev/null \
      && ok "plugin.json is valid JSON" || err "plugin.json is not valid JSON"
    python3 -c "import json,sys; json.load(open('.claude-plugin/marketplace.json'))" 2>/dev/null \
      && ok "marketplace.json is valid JSON" || err "marketplace.json is not valid JSON"
  else warn "python3 unavailable - skipped JSON validation"; fi
else err "missing .claude-plugin/plugin.json"; fi
echo

# ---------------------------------------------------------------- summary
echo "==> Summary"
printf '    reference files : %s\n' "$(find skills -path '*/references/*.md' | wc -l | tr -d ' ')"
printf '    template files  : %s\n' "$(find skills -path '*/templates/*.md' | wc -l | tr -d ' ')"
printf '    total markdown  : %s\n' "$(find . -name '*.md' -not -path './node_modules/*' | wc -l | tr -d ' ')"
printf '    total lines     : %s\n' "$(find . -name '*.md' -not -path './node_modules/*' -exec cat {} + | wc -l | tr -d ' ')"
printf '    errors          : %s\n' "$ERRORS"
printf '    warnings        : %s\n' "$WARNINGS"
echo
if (( ERRORS > 0 )); then echo "FAILED"; exit 1; fi
echo "PASSED"
