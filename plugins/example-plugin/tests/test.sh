#!/usr/bin/env bash
# Model-free checks for example-plugin. Free and fast: run them on every change.
# Usage: plugins/example-plugin/tests/test.sh   (or: mise run test)
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fails=0
check() { # check <name> <command...>
  local name="$1"; shift
  if "$@"; then echo "ok   $name"; else echo "FAIL $name"; fails=$((fails + 1)); fi
}

validate() { claude plugin validate "$root" >"${TMPDIR:-/tmp}/example-plugin-validate.log" 2>&1 || { cat "${TMPDIR:-/tmp}/example-plugin-validate.log"; return 1; }; }
check "manifest, skill, command and agent pass claude plugin validate" validate

hook_out="$(echo '{"hook_event_name":"SessionStart"}' | "$root/hooks/session-start.sh")"
has_codeword() { jq -e '.hookSpecificOutput.additionalContext | contains("MARIGOLD-42")' <<<"$hook_out" >/dev/null; }
check "session-start hook prints JSON with the codeword" has_codeword

# shellcheck disable=SC2016 # literal ${CLAUDE_PLUGIN_ROOT} and $1 on purpose
check "hooks.json points at a script that exists and is executable" \
  test -x "$root/$(jq -r '.hooks.SessionStart[0].hooks[0].command' "$root/hooks/hooks.json" | sed 's|^"${CLAUDE_PLUGIN_ROOT}/||; s|"$||')"

# shellcheck disable=SC2016
check "every eval case has a prompt and at least one grader" \
  bash -c 'for d in "$1"/evals/*/; do [ -f "$d/prompt.md" ] && ls "$d"/graders/*.md >/dev/null || exit 1; done' _ "$root"

if [ "$fails" -gt 0 ]; then echo "$fails check(s) failed"; exit 1; fi
echo "all checks passed"
