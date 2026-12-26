#!/usr/bin/env bash
# Run a plugin's eval suite with `claude plugin eval` and write a Markdown summary.
# People, agents and CI all run this the same way:  mise run eval [-- extra claude plugin eval options]
# It costs money (one model call per case per run), so run it when a skill, hook,
# command or agent changed, not on every commit. `mise run test` is the free check.
#
# Settings (environment variables, all optional):
#   EVAL_PLUGIN        plugin folder            (default: plugins/example-plugin)
#   EVAL_CASE          case name glob           (default: all cases)
#   EVAL_MODEL         model under test         (default: claude-haiku-5-5, the cheapest)
#   EVAL_JUDGE_MODEL   model for llm graders    (default: same as EVAL_MODEL)
#   EVAL_RUNS          runs per case            (default: 1)
#   EVAL_ABLATION      none | with-without      (default: none, half the cost)
#   EVAL_MAX_COST_USD  hard cost ceiling        (default: 1)
#   EVAL_OUT           results folder           (default: eval-results)
# Credentials: ANTHROPIC_API_KEY in the environment, or a logged-in claude.
# Exit code: that of `claude plugin eval` (0 all cases passed, 1 failed, 2 cost ceiling hit).
set -euo pipefail

plugin="${EVAL_PLUGIN:-plugins/example-plugin}"
out="${EVAL_OUT:-eval-results}"
model="${EVAL_MODEL:-claude-haiku-5-5}"
args=(
  "$plugin"
  --trust-plugin
  --no-publish
  --model "$model"
  --judge-model "${EVAL_JUDGE_MODEL:-$model}"
  --runs "${EVAL_RUNS:-1}"
  --ablation "${EVAL_ABLATION:-none}"
  --max-cost-usd "${EVAL_MAX_COST_USD:-1}"
  --output-dir "$out"
)
[ -n "${EVAL_CASE:-}" ] && args+=(--case "$EVAL_CASE")

mkdir -p "$out"
rc=0
claude plugin eval "${args[@]}" "$@" || rc=$?

result="$out/aggregate-result.json"
# The summary is best effort: a broken result file must not hide the eval's own exit code.
if [ -f "$result" ] && jq -r --arg rc "$rc" '
    "## Plugin evals: \(.aggregates.casesPassed) of \(.aggregates.casesTotal) cases passed",
    "",
    "| Case | Score | Errors |",
    "| --- | --- | --- |",
    (.cases[] | "| \(.name) | \(.aggregates.score) | \([.arms.with[]?.error // empty] | length) |"),
    "",
    "Cost: $\(if .costUsd then (.costUsd * 10000 | round / 10000) else "?" end), \(.durationSeconds // "?") s, Claude Code \(.claudeVersion // "?"), exit code \($rc)" +
      (if .partial then ", partial: \(.partialReason)" else "" end) + "."
  ' "$result" >"$out/summary.md"; then
  :
else
  printf '## Plugin evals\n\nNo readable result file was written (exit code %s). See the log above.\n' "$rc" >"$out/summary.md"
fi
cat "$out/summary.md"
exit "$rc"
