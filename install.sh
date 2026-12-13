#!/usr/bin/env bash
# tinted-ui-tokens-skills — one-command installer (macOS / Linux / Git Bash)
#
#   ./install.sh                      install to ~/.workbuddy/skills/tinted-ui-tokens-skills
#   ./install.sh --agent cursor       also wire the Cursor rule into the current project
#   ./install.sh --dest /some/path    custom install location
#   ./install.sh --force              overwrite an existing install
#   ./install.sh --list               show supported agent names
#
# Works offline when run from inside the repo. If run as a standalone downloaded
# script, it clones the repository first. No dependencies beyond bash + git + python3.
set -euo pipefail

SKILL_NAME="tinted-ui-tokens-skills"
REPO_URL="https://github.com/truman-t3/tinted-ui-tokens-skills"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${HOME}/.workbuddy/skills/${SKILL_NAME}"
AGENT=""
FORCE=0

AGENTS="workbuddy claude-code cursor codex cline aider windsurf copilot gemini-cli kiro roocode kilocode trae codebuddy augment"

die()  { printf 'error: %s\n' "$*" >&2; exit 1; }
info() { printf '  %s\n' "$*"; }

usage() {
  cat <<EOF
Usage: ./install.sh [--agent NAME] [--dest DIR] [--force] [--list] [--help]

Installs the skill into ~/.workbuddy/skills/${SKILL_NAME} (override with --dest).
With --agent NAME, also copies that agent's native rule file into the CURRENT
working directory at the path the agent expects.

Options:
  --agent NAME   wire up an agent rule (see --list)
  --dest DIR     install location (default: ~/.workbuddy/skills/${SKILL_NAME})
  --force        replace an existing install
  --list         list supported agent names
  -h, --help     show this help
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --agent)  AGENT="${2:-}"; shift 2 ;;
    --dest)   DEST="${2:-}"; shift 2 ;;
    --force)  FORCE=1; shift ;;
    --list)   printf '%s\n' "$AGENTS"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1 (try --help)" ;;
  esac
done

# --- resolve source -----------------------------------------------------------
if [ -f "${SCRIPT_DIR}/SKILL.md" ] && [ -f "${SCRIPT_DIR}/scripts/generate_tokens.py" ]; then
  SRC="$SCRIPT_DIR"
  CLONED=0
else
  command -v git >/dev/null 2>&1 || die "git not found (needed to clone when running outside the repo)"
  SRC="$(mktemp -d)/${SKILL_NAME}"
  printf 'Cloning %s ...\n' "$REPO_URL"
  git clone --depth 1 "$REPO_URL" "$SRC" >/dev/null 2>&1 || die "clone failed: $REPO_URL"
  CLONED=1
fi

# --- agent rule mapping -------------------------------------------------------
agent_src() {
  case "$1" in
    cursor)      echo "agents/cursor/tinted-ui-tokens-skills.mdc" ;;
    codex)       echo "agents/codex/AGENTS.md" ;;
    cline)       echo "agents/cline/.clinerules" ;;
    aider)       echo "agents/aider/CONVENTIONS.md" ;;
    windsurf)    echo "agents/windsurf/.windsurfrules" ;;
    copilot)     echo "agents/copilot/copilot-instructions.md" ;;
    gemini-cli)  echo "agents/gemini-cli/GEMINI.md" ;;
    kiro|roocode|kilocode|trae|codebuddy|augment) echo "agents/$1/tinted-ui-tokens.md" ;;
    workbuddy|claude-code) echo "" ;;
    *) return 1 ;;
  esac
}

agent_dest() {
  case "$1" in
    cursor)      echo ".cursor/rules/tinted-ui-tokens-skills.mdc" ;;
    codex)       echo "AGENTS.md" ;;
    cline)       echo ".cline/rules/tinted-ui-tokens-skills" ;;
    aider)       echo "CONVENTIONS.md" ;;
    windsurf)    echo ".windsurfrules" ;;
    copilot)     echo ".github/copilot-instructions.md" ;;
    gemini-cli)  echo "GEMINI.md" ;;
    kiro)        echo ".kiro/steering/tinted-ui-tokens.md" ;;
    roocode|kilocode) echo ".roo/rules/tinted-ui-tokens.md" ;;
    trae)        echo ".trae/rules/tinted-ui-tokens.md" ;;
    codebuddy)   echo ".codebuddy/rules/tinted-ui-tokens.md" ;;
    augment)     echo ".augment/rules/tinted-ui-tokens.md" ;;
    workbuddy|claude-code) echo "" ;;
    *) return 1 ;;
  esac
}

if [ -n "$AGENT" ]; then
  agent_src  "$AGENT" >/dev/null || die "unknown agent '$AGENT' (see --list)"
  agent_dest "$AGENT" >/dev/null || die "unknown agent '$AGENT' (see --list)"
fi

# --- install ------------------------------------------------------------------
printf 'Installing %s\n' "$SKILL_NAME"

if [ -e "$DEST" ]; then
  if [ "$FORCE" -eq 1 ]; then
    # Only ever remove the exact install directory we own, never a broad path.
    [ -n "$DEST" ] && [ "$DEST" != "/" ] && [ "$DEST" != "$HOME" ] \
      || die "refusing unsafe --force target: $DEST"
    rm -rf -- "$DEST" || die "could not replace $DEST"
    info "replaced existing install"
  else
    die "$DEST already exists — pass --force to replace it"
  fi
fi

mkdir -p "$(dirname "$DEST")"
mkdir -p "$DEST"

# Copy the skill payload, excluding VCS / caches / examples gallery assets.
( cd "$SRC" && tar -cf - \
    --exclude='./.git' \
    --exclude='*/__pycache__' \
    --exclude='*.pyc' \
    . ) | ( cd "$DEST" && tar -xf - )

info "installed -> $DEST"

# --- optional agent rule ------------------------------------------------------
if [ -n "$AGENT" ] && [ "$AGENT" != "workbuddy" ]; then
  REL_SRC="$(agent_src "$AGENT")"
  REL_DST="$(agent_dest "$AGENT")"
  if [ -n "$REL_SRC" ]; then
    TARGET="$(pwd)/${REL_DST}"
    if [ -e "$TARGET" ] && [ "$FORCE" -eq 0 ]; then
      info "SKIPPED $REL_DST (already exists; use --force to overwrite)"
    else
      mkdir -p "$(dirname "$TARGET")"
      cp "${DEST}/${REL_SRC}" "$TARGET"
      info "rule -> $REL_DST"
    fi
  else
    info "no rule file needed for $AGENT (the SKILL.md is picked up automatically)"
  fi
fi

[ "$CLONED" -eq 0 ] || rm -rf -- "$(dirname "$SRC")"

# --- verify -------------------------------------------------------------------
[ -f "${DEST}/SKILL.md" ] || die "install verification failed: SKILL.md missing"
[ -f "${DEST}/scripts/generate_tokens.py" ] || die "install verification failed: generator missing"

VERSION="$(grep -m1 '^version:' "${DEST}/SKILL.md" | awk '{print $2}')"
printf '\nDone. %s v%s installed.\n' "$SKILL_NAME" "$VERSION"
printf 'Try it:  python %s/scripts/generate_tokens.py --brand "#2563EB"\n' "$DEST"
