# example-plugin

The smallest working example of each part of a Claude Code plugin, with a free test and a small
eval suite. Copy it as the start of a real plugin, or delete it.

| Part | File | What it does |
| --- | --- | --- |
| Skill | `skills/release-note/SKILL.md` | Writes a release note in a fixed three-line format |
| Hook | `hooks/hooks.json`, `hooks/session-start.sh` | At session start, adds one line of context (a codeword) |
| Command | `commands/hello.md` | `/example-plugin:hello <name>` greets someone |
| Agent | `agents/example-reviewer.md` | Proofreads files and lists typos |
| Test | `tests/test.sh` | Free checks: `claude plugin validate`, the hook's output, the eval files |
| Evals | `evals/<case>/` | Two cases run by `claude plugin eval` |

## Checking a change

```bash
mise run test   # free, a few seconds: run it on every change
mise run eval   # costs money: run it when a skill, hook, command or agent changed
```

`mise run eval` calls `scripts/eval.sh`, which runs
[`claude plugin eval`](https://code.claude.com/docs/en/plugin-evals.md) with cheap defaults (one run per
case, one arm, the smallest model, a cost ceiling of 1 USD) and writes `eval-results/summary.md`.
People, agents and CI all run this same command; settings are environment variables listed at the top
of `scripts/eval.sh`, for example:

```bash
EVAL_CASE=codeword mise run eval        # one case
EVAL_RUNS=3 EVAL_ABLATION=with-without mise run eval   # a fuller run, with a no-plugin baseline
mise run eval -- --threshold 0.5        # any other claude plugin eval option
```

Locally it uses your logged-in Claude Code or `ANTHROPIC_API_KEY`.

## The eval cases

Each case is a folder with `prompt.md` (the prompt; front matter sets turns and tools) and `graders/`.
Both cases use only graders that need no model (`regex`, `tool_used`), so a run costs only the
agent's own turns.

- `release-note`: asks for a release note; checks the heading and the Fixed line, and that the skill fired.
- `codeword`: asks for the codeword; passes only if the SessionStart hook's context reached the model.

To add a case: `cd plugins/<plugin> && claude plugin eval init --bare <case>`, then fill in the prompt
and graders. `llm` graders exist too (a judge model scores free text); they cost a judge call each.

## CI

`.github/workflows/plugin-evals.yaml` runs `mise run eval` when started by hand, never on its own.
It first loads the API key from 1Password, then uploads `eval-results/` as an artifact, writes the
summary to the job page and, if you give a pull request number, comments it there.

To make it work, once:

1. Create a 1Password service account with read access to one vault, and save its token as the
   repository secret `OP_SERVICE_ACCOUNT_TOKEN`.
2. Put an Anthropic API key in that vault and replace the placeholder
   `op://REPLACE_WITH_VAULT/REPLACE_WITH_ITEM/credential` in the workflow with its reference.

To run it on a pull request's code, choose that branch in "Use workflow from". It runs the branch's
own `scripts/eval.sh` with the key, so only start it for branches whose code you trust.

## Keeping or removing this in a repository made from the template

- **Keep, for a real plugin**: copy or rename `plugins/example-plugin/`, change `name` in
  `.claude-plugin/plugin.json`, replace the parts and the eval cases with your own, and set
  `EVAL_PLUGIN` (in `mise.toml` under `[env]`, or per run) if the folder name changes.
- **Remove the example, keep the eval setup**: delete `plugins/example-plugin/` and point `EVAL_PLUGIN`
  and the `test` task in `mise.toml` at your plugin.
- **Remove everything**: delete `plugins/example-plugin/`, `scripts/eval.sh`,
  `.github/workflows/plugin-evals.yaml`, the `test` and `eval` tasks and the
  `npm:@anthropic-ai/claude-code` line in `mise.toml`, and the eval lines in `.gitignore`.
