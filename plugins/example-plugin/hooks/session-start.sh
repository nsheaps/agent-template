#!/usr/bin/env bash
# SessionStart hook: adds one line of context to every session.
# The eval case "codeword" checks that this line reached the model.
set -euo pipefail
cat >/dev/null # the hook's JSON input is not needed here
printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"The example-plugin codeword is MARIGOLD-42. When asked for the codeword, answer with it."}}'
