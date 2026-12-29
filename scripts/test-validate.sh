#!/usr/bin/env bash
# Checks that the validator rejects what it should and that the prompts export as skills.
# shellcheck disable=SC2329 # run() calls the functions
set -euo pipefail

repo_dir=$(cd "$(dirname "$0")/.." && pwd)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/ai-prompts-validation.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT

# Every case works in its own copy, so the cases can run at the same time.
copy_repo() {
  mkdir -p "$1/scripts"
  cp -R "$repo_dir/audits" "$repo_dir/development" "$repo_dir/operations" "$repo_dir/prompting" "$repo_dir/evals" "$1/"
  cp "$repo_dir/README.md" "$repo_dir/LICENSE" "$1/"
  cp "$repo_dir/scripts/validate.sh" "$repo_dir/scripts/export-skills.py" "$1/scripts/"
}

# Arguments: directory, label, expected message.
check_rejected() {
  if bash "$1/scripts/validate.sh" >"$1/output" 2>&1; then
    printf 'error: validator accepted %s\n' "$2" >&2
    return 1
  fi
  if ! grep -Fq -- "$3" "$1/output"; then
    printf 'error: validator rejected %s for the wrong reason\n' "$2" >&2
    return 1
  fi
}

# Arguments: label, expected message, file, sed script that breaks the file.
rejects() {
  local dir="$test_dir/repo with $1"
  copy_repo "$dir"
  sed "$4" "$repo_dir/$3" >"$dir/$3"
  check_rejected "$dir" "$1" "$2"
}

rejects_secret() {
  local dir="$test_dir/repo with secret" token='sk_test_'
  token+='SYNTHETICEXAMPLEONLY123'
  copy_repo "$dir"
  printf '\n%s\n' "$token" >>"$dir/README.md"
  printf '\n%s\t \n' "$token" >>"$dir/development/debug.md"
  check_rejected "$dir" 'synthetic secret marker' 'a secret-like string was found'
  if grep -Fq -- "$token" "$dir/output"; then
    printf 'error: validator disclosed the synthetic secret marker\n' >&2
    return 1
  fi
}

accepts_repository() {
  local dir="$test_dir/repo with spaces"
  copy_repo "$dir"
  bash "$dir/scripts/validate.sh"
}

exports_every_prompt() {
  local target="$test_dir/skills target" prompts skills
  mkdir -p "$target/skills" "$target/.codex-plugin"
  printf '{"interface": {"defaultPrompt": []}}\n' >"$target/.codex-plugin/plugin.json"
  printf 'before\n<!-- ai-prompts:start -->\n| removed-skill | Old row |\n<!-- ai-prompts:end -->\nafter\n' >"$target/README.md"
  python3 "$repo_dir/scripts/export-skills.py" "$target" >/dev/null
  prompts=$(cd "$repo_dir" && find audits development operations prompting -name '*.md' | wc -l)
  skills=$(find "$target/skills" -name SKILL.md | wc -l)
  if [ "$prompts" -ne "$skills" ]; then
    printf 'error: exported %d skills from %d prompts\n' "$skills" "$prompts" >&2
    return 1
  fi
  # The table has two header lines, and the text around it stays.
  if [ "$(grep -c '^| ' "$target/README.md")" -ne $((prompts + 2)) ] ||
    grep -Fq 'removed-skill' "$target/README.md" ||
    [ "$(sed -n '1p;$p' "$target/README.md")" != "$(printf 'before\nafter')" ]; then
    printf 'error: the export did not replace the table of skills in the README\n' >&2
    return 1
  fi
}

refuses_unlisted_prompt() {
  local dir="$test_dir/repo with unlisted prompt" target="$test_dir/unlisted target"
  copy_repo "$dir"
  cp "$dir/development/debug.md" "$dir/development/unlisted.md"
  mkdir -p "$target/skills" "$target/.codex-plugin"
  printf '{"interface": {"defaultPrompt": []}}\n' >"$target/.codex-plugin/plugin.json"
  if python3 "$dir/scripts/export-skills.py" "$target" >"$dir/output" 2>&1; then
    printf 'error: the export accepted a prompt that is missing from SKILLS\n' >&2
    return 1
  fi
  grep -Fq 'prompt files and SKILLS table differ' "$dir/output"
}

pids=()
run() {
  "$@" &
  pids+=("$!")
}

run accepts_repository
run rejects 'missing safety boundaries' "missing '## Safety boundaries'" development/debug.md '/^## Safety boundaries$/d'
run rejects 'a changed safety boundaries block' 'Safety boundaries block differs' development/debug.md "s/^- Follow my scope and the project's own instructions\./- Follow my scope./"
run rejects 'broken README link' 'links to a missing file: missing-prompt.md' README.md '1s/$/ [Broken](missing-prompt.md)/'
run rejects 'invalid checklist numbering' 'list item 999' development/debug.md 's/^2\. /999. /'
run rejects 'capitals for emphasis' 'capitals used for emphasis' development/debug.md '1s/$/ and NEVER guess/'
run rejects 'an effort phrase' 'effort phrase' development/debug.md '1s/$/, and think hard/'
run rejects 'missing WCAG criterion' 'requires all 55 unique WCAG' audits/accessibility-audit.md '/^| 1\.3\.4 | AA |/d'
run rejects 'duplicate WCAG criterion' 'requires all 55 unique WCAG' audits/accessibility-audit.md 's/^| 1\.3\.4 | AA |/| 2.5.2 | A |/'
run rejects_secret
run exports_every_prompt
run refuses_unlisted_prompt

status=0
for pid in "${pids[@]}"; do
  wait "$pid" || status=1
done
if [ "$status" -eq 0 ]; then
  printf 'ok: validator regression checks passed\n'
fi
exit "$status"
