#!/usr/bin/env bash
# Install fintech-claude-skills into a project or into your personal skills directory.
#
#   ./scripts/install.sh                 # symlink into ./.claude/skills (project, recommended)
#   ./scripts/install.sh --copy          # copy instead of symlink (for committing to the repo)
#   ./scripts/install.sh --user          # symlink into ~/.claude/skills (all your projects)
#   ./scripts/install.sh --target <dir>  # install into a specific project directory
#   ./scripts/install.sh --uninstall     # remove the installed skills
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="link"; SCOPE="project"; TARGET=""; UNINSTALL=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --copy)      MODE="copy"; shift ;;
    --user)      SCOPE="user"; shift ;;
    --target)    TARGET="$2"; shift 2 ;;
    --uninstall) UNINSTALL=1; shift ;;
    -h|--help)   sed -n '2,10p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

if [[ "$SCOPE" == "user" ]]; then
  DEST="$HOME/.claude/skills"
else
  DEST="${TARGET:-$PWD}/.claude/skills"
fi

SKILLS=(fintech-engineer fintech-platform-uiux fintech-audit)

if (( UNINSTALL )); then
  for s in "${SKILLS[@]}"; do
    if [[ -e "$DEST/$s" || -L "$DEST/$s" ]]; then rm -rf "$DEST/$s"; echo "removed $DEST/$s"; fi
  done
  exit 0
fi

mkdir -p "$DEST"
for s in "${SKILLS[@]}"; do
  if [[ -e "$DEST/$s" || -L "$DEST/$s" ]]; then
    echo "exists, replacing: $DEST/$s"
    rm -rf "$DEST/$s"
  fi
  if [[ "$MODE" == "copy" ]]; then
    cp -R "$SRC/skills/$s" "$DEST/$s"
    echo "copied   $DEST/$s"
  else
    ln -s "$SRC/skills/$s" "$DEST/$s"
    echo "linked   $DEST/$s -> $SRC/skills/$s"
  fi
done

echo
echo "Installed into $DEST"
echo "Start Claude Code in that directory and run:  /fintech-engineer"
echo
if [[ "$MODE" == "link" ]]; then
  echo "Note: symlinks keep the skills updated with 'git pull' in $SRC."
  echo "      Use --copy if you want to commit the skills into the project repo."
fi
echo "Note: cross-skill references (e.g. ../fintech-audit/references/...) resolve"
echo "      because all three skills are installed as siblings."
