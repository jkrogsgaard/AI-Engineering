#!/bin/sh
# Deterministic part of an AI Engineering baseline audit. Run from the target repository root.
# Exit 0: no errors (warnings are audit candidates, not verdicts). Exit 1: invalid provenance marker.
# Exit 2: this is the baseline source repository. Exit 64: usage error.

set -eu

usage() {
  printf 'usage: %s [--require-marker] [--expect-version N] [--expect-commit SHA]\n' "$0" >&2
  exit 64
}

require_marker=0
expect_version=
expect_commit=
while [ $# -gt 0 ]; do
  case "$1" in
    --require-marker) require_marker=1; shift ;;
    --expect-version) [ $# -ge 2 ] || usage; expect_version=$2; require_marker=1; shift 2 ;;
    --expect-commit) [ $# -ge 2 ] || usage; expect_commit=$2; require_marker=1; shift 2 ;;
    *) usage ;;
  esac
done

if [ -f BOOTSTRAP.md ] && [ -f MAINTENANCE.md ] && [ -f templates/.ai-engineering.yml ]; then
  printf 'error: this is the AI Engineering baseline source repository; maintain it per its MAINTENANCE.md instead of adopting the baseline here\n' >&2
  exit 2
fi

warn() {
  printf 'warning: %s\n' "$*"
}

IFS='
'

printf 'AI setup inventory:\n'
inventory=$(find . \( -name .git -o -name node_modules -o -name vendor \) -prune -o -type f \( \
  -name AGENTS.md -o -name AGENTS.override.md -o -name CLAUDE.md -o -name CLAUDE.local.md \
  -o -name SKILL.md -o -name PLANS.md -o -name 'AI_*.md' -o -name '*.mdc' \
  -o -name copilot-instructions.md -o -name '*.instructions.md' -o -name .mcp.json -o -name .ai-engineering.yml \
  -o -path './.claude/*' -o -path './.codex/*' -o -path './.cursor/rules/*' \) -print | sort)
if [ -z "$inventory" ]; then
  printf '  (none)\n'
else
  for path in $inventory; do
    printf '  %6s lines  %s\n' "$(wc -l < "$path" | tr -d ' ')" "${path#./}"
  done
fi

# Thresholds and patterns follow BOOTSTRAP.md sections 5.1, 5.3, 5.6, and 11; update them with the baseline.
for path in $inventory; do
  case "$path" in
    */AGENTS.md|*/CLAUDE.md)
      lines=$(wc -l < "$path" | tr -d ' ')
      [ "$lines" -lt 150 ] || warn "${path#./} has $lines lines; 150+ is a signal to remove, scope, or relocate content (BOOTSTRAP.md section 5.1)"
      ;;
    */AI_*CONTEXT*.md)
      warn "${path#./} looks like a parallel AI-context document (BOOTSTRAP.md section 5.6)"
      ;;
  esac
done

if [ -f AGENTS.md ] && [ -f CLAUDE.md ] && ! grep -q '@AGENTS.md' CLAUDE.md; then
  warn 'CLAUDE.md does not import @AGENTS.md; check that it is not a second copy of the instructions (BOOTSTRAP.md section 5.3)'
fi

for path in $inventory; do
  case "$path" in
    *.md|*.mdc)
      { grep -nE 'CRITICAL|YOU MUST' "$path" || true; grep -niE 'if in doubt|double-check' "$path" || true; } |
        while IFS= read -r hit; do
          warn "compensatory-pattern candidate (BOOTSTRAP.md section 11): ${path#./}:$hit"
        done
      ;;
  esac
done

marker=.ai-engineering.yml
errors=0

fail() {
  printf 'error: %s: %s\n' "$marker" "$*" >&2
  errors=$((errors + 1))
}

field() {
  sed -n "s/^  $1:[[:space:]]*//p" "$marker" | head -n 1 | sed 's/[[:space:]]*$//; s/^"\(.*\)"$/\1/'
}

if [ -f "$marker" ]; then
  grep -qx 'baseline:' "$marker" || fail "missing top-level 'baseline:' key"
  [ "$(field id)" = ai-engineering-bootstrap ] || fail "baseline.id must be ai-engineering-bootstrap"
  [ -n "$(field repository)" ] || fail 'baseline.repository is missing'

  version=$(field version)
  case "$version" in
    ''|*[!0-9]*) fail "baseline.version must be an integer, got '$version'" ;;
  esac

  commit=$(field source_commit)
  printf '%s\n' "$commit" | grep -Eqx '[0-9a-f]{40}' ||
    fail "baseline.source_commit must be a full 40-character commit SHA, never a branch name or placeholder, got '$commit'"

  reviewed=$(field last_reviewed)
  if printf '%s\n' "$reviewed" | grep -Eqx '[0-9]{4}-[0-9]{2}-[0-9]{2}'; then
    [ "$(printf '%s' "$reviewed" | tr -d -)" -le "$(date +%Y%m%d)" ] || fail "baseline.last_reviewed $reviewed is in the future"
  else
    fail "baseline.last_reviewed must be YYYY-MM-DD, got '$reviewed'"
  fi

  [ -z "$expect_version" ] || [ "$version" = "$expect_version" ] ||
    fail "baseline.version is '$version' but the reviewed upstream VERSION is $expect_version"
  [ -z "$expect_commit" ] || [ "$commit" = "$expect_commit" ] ||
    fail "baseline.source_commit is '$commit' but the reviewed upstream commit is $expect_commit"

  [ "$errors" -gt 0 ] || printf 'Recorded baseline: v%s at %s, reviewed %s\n' "$version" "$commit" "$reviewed"
elif [ "$require_marker" -eq 1 ]; then
  fail 'not found'
else
  printf 'No %s: first bootstrap, or the repository does not take part in baseline upgrades\n' "$marker"
fi

[ "$errors" -eq 0 ] || exit 1
