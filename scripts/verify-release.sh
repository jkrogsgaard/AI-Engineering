#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$script_dir/.."

version=$(tr -d '[:space:]' < VERSION)

case "$version" in
  ''|*[!0-9]*)
    printf 'VERSION must contain one integer\n' >&2
    exit 1
    ;;
esac

previous_version=$((version - 1))
migration="migrations/v${previous_version}-to-v${version}.md"

test -f BOOTSTRAP.md
test -f CHANGELOG.md
test -f MAINTENANCE.md
test -f "$migration"
test -f templates/.ai-engineering.yml
test -f .github/workflows/verify-baseline.yml
test -x scripts/verify-release.sh

grep -Fqx "**Baseline version: v${version}**" BOOTSTRAP.md
grep -Fqx "Current version: **v${version}**." README.md
grep -Fqx "  version: ${version}" templates/.ai-engineering.yml
grep -Fqx '  id: ai-engineering-bootstrap' templates/.ai-engineering.yml
grep -Fqx '  repository: jkrogsgaard/AI-Engineering' templates/.ai-engineering.yml
grep -Fqx '  source_commit: "<exact-upstream-commit>"' templates/.ai-engineering.yml
grep -Fqx "# Migration: v${previous_version} to v${version}" "$migration"
grep -Eq "^## v${version} - [0-9]{4}-[0-9]{2}-[0-9]{2}$" CHANGELOG.md
grep -Fqx '        run: ./scripts/verify-release.sh' .github/workflows/verify-baseline.yml

for heading in Added Changed Removed Reassess Preserve Verification; do
  grep -Fqx "## ${heading}" "$migration"
done

release_section=$(awk -v prefix="## v${version} " '
  index($0, prefix) == 1 { active = 1 }
  active && /^## v[0-9]+ / && index($0, prefix) != 1 { exit }
  active { print }
' CHANGELOG.md)

printf '%s\n' "$release_section" | grep -Fqx '### Removed'
printf '%s\n' "$release_section" | grep -Fqx '### Maintenance review'

if printf '%s\n' "$release_section" | grep -Eqi 'maintenance review pending|self-audit pending'; then
  printf 'Current changelog maintenance review is still pending\n' >&2
  exit 1
fi

chain_version=4
while [ "$chain_version" -lt "$version" ]; do
  next_version=$((chain_version + 1))
  test -f "migrations/v${chain_version}-to-v${next_version}.md"
  chain_version=$next_version
done

references=$(grep -rhoE 'v[0-9]+-to-v[0-9]+' BOOTSTRAP.md README.md CHANGELOG.md migrations | sort -u)
for reference in $references; do
  test -f "migrations/${reference}.md"
done

for skill in skills/*/; do
  skill_name=$(basename "$skill")
  skill_file="${skill}SKILL.md"
  test -f "$skill_file"
  test "$(sed -n '1p' "$skill_file")" = '---'
  grep -Fqx "name: ${skill_name}" "$skill_file"
  grep -Eq '^description: ' "$skill_file"
  for target in $(grep -oE '\]\([^)#]+\)' "$skill_file" | sed 's/^](//; s/)$//' | grep -Ev '^[a-z]+://'); do
    test -e "${skill}${target}"
  done
  if [ -f "${skill}evals/evals.json" ]; then
    python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(0 if d.get("skill_name")==sys.argv[2] else 1)' "${skill}evals/evals.json" "$skill_name"
  fi
done

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

test ! -e .ai-engineering.yml ||
  fail 'A root .ai-engineering.yml would make this source repository an adoption target; markers belong in participating repositories'

agents_lines=$(wc -l < AGENTS.md | tr -d ' ')
test "$agents_lines" -le 100 ||
  fail "AGENTS.md has ${agents_lines} lines; the always-loaded root instruction budget is 100"

for file in BOOTSTRAP.md "$migration" README.md AGENTS.md MAINTENANCE.md skills/*/SKILL.md; do
  for section in $(grep -oE 'sections? [0-9]+(\.[0-9]+)?( and [0-9]+(\.[0-9]+)?)?' "$file" | grep -oE '[0-9]+(\.[0-9]+)?'); do
    escaped=$(printf '%s' "$section" | sed 's/\./\\./')
    case "$section" in
      *.*) grep -Eq "^## ${escaped} " BOOTSTRAP.md ;;
      *) grep -Eq "^# ${escaped}\. " BOOTSTRAP.md ;;
    esac || fail "${file} refers to section ${section}, which BOOTSTRAP.md does not have"
  done
done

duplicates=$(awk 'length($0) >= 60' BOOTSTRAP.md | sort | uniq -d)
test -z "$duplicates" || fail "BOOTSTRAP.md repeats these lines verbatim:
${duplicates}"

for file in README.md AGENTS.md MAINTENANCE.md CHANGELOG.md migrations/*.md skills/*/SKILL.md; do
  base=$(dirname "$file")
  for target in $(grep -oE '\]\([^)#]+\)' "$file" | sed 's/^](//; s/)$//' | grep -Ev '^[a-z]+://'); do
    test -e "${base}/${target}" || fail "${file} links to ${target}, which does not exist"
  done
  for path in $(grep -oE '`[^` ]+/[^` ]*`' "$file" | tr -d '`'); do
    case "$path" in
      /*) continue ;;
    esac
    test -e "${path%%/*}" || test -e "${base}/${path%%/*}" || continue
    test -e "$path" || test -e "${base}/${path}" || fail "${file} refers to ${path}, which does not exist"
  done
done

for skill_file in skills/*/SKILL.md; do
  skill_lines=$(wc -l < "$skill_file" | tr -d ' ')
  test "$skill_lines" -lt 500 || fail "${skill_file} has ${skill_lines} lines; Agent Skills recommends under 500"
  python3 - "$skill_file" <<'EOF' || exit 1
import re
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
match = re.match(r"---\n(.*?)\n---\n", text, re.S)
if not match:
    sys.exit(f"{path}: missing YAML frontmatter")

fields = {}
key = None
for line in match.group(1).split("\n"):
    field = re.match(r"([a-z-]+):\s*(.*)$", line)
    if field:
        key = field.group(1)
        fields[key] = field.group(2).strip()
    elif key and line.startswith(" "):
        fields[key] = (fields[key] + " " + line.strip()).strip()


def value(name):
    raw = fields.get(name, "")
    raw = re.sub(r"^[>|][-+]?\s*", "", raw)
    return raw.strip().strip("\"'")


name = value("name")
if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", name) or len(name) > 64:
    sys.exit(f"{path}: name '{name}' must be 1-64 lowercase letters, digits, and single inner hyphens")
description = value("description")
if not 1 <= len(description) <= 1024:
    sys.exit(f"{path}: description must be 1-1024 characters, has {len(description)}")
if "compatibility" in fields and not 1 <= len(value("compatibility")) <= 500:
    sys.exit(f"{path}: compatibility must be 1-500 characters")


def sentences(source):
    body = re.sub(r"^---\n.*?\n---\n", "", source, flags=re.S)
    body = re.sub(r"```.*?```", "", body, flags=re.S)
    body = re.sub(r"\s+", " ", body)
    return {s.strip().lower() for s in re.split(r"(?<=[.!?])\s+", body) if len(s.strip()) >= 60}


copied = sentences(text) & sentences(open("BOOTSTRAP.md", encoding="utf-8").read())
if copied:
    sys.exit(f"{path} copies bootstrap guidance verbatim instead of pointing to it:\n" + "\n".join(sorted(copied)))
EOF
done

checker="$PWD/skills/ai-engineering-upgrade/scripts/check-setup.sh"
test -x "$checker"
checker_status=0
sh "$checker" >/dev/null 2>&1 || checker_status=$?
test "$checker_status" -eq 2 || fail "check-setup.sh must refuse the baseline source repository with status 2, got ${checker_status}"

fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
fixture_commit=0123456789abcdef0123456789abcdef01234567
sed -e "s/^  version: .*/  version: ${version}/" \
  -e "s/^  source_commit: .*/  source_commit: \"${fixture_commit}\"/" \
  -e 's/^  last_reviewed: .*/  last_reviewed: "2000-01-01"/' \
  templates/.ai-engineering.yml > "$fixture/.ai-engineering.yml"
(cd "$fixture" && sh "$checker" --expect-version "$version" --expect-commit "$fixture_commit") >/dev/null ||
  fail 'check-setup.sh rejects a marker built from templates/.ai-engineering.yml'
sed -i.bak 's/^  source_commit: .*/  source_commit: main/' "$fixture/.ai-engineering.yml"
if (cd "$fixture" && sh "$checker") >/dev/null 2>&1; then
  fail 'check-setup.sh accepts a branch name as source_commit'
fi

secret_pattern='gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|xox[abprs]-[A-Za-z0-9-]{10,}|(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}'
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  secret_hits=$(git ls-files -z | xargs -0 grep -lE "$secret_pattern" || true)
else
  secret_hits=$(find . -path ./.git -prune -o -type f -exec grep -lE "$secret_pattern" {} + || true)
fi
test -z "$secret_hits" || fail "These files match a credential pattern:
${secret_hits}"

printf 'Baseline v%s release verification passed\n' "$version"
