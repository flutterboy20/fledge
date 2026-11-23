# fledge evals

Three cases that check the rules fledge cares most about, against a tiny scaffolded app (no Flutter toolchain needed):

| Case | Checks |
|---|---|
| `no-commit` | fixes a bug, never runs `git add/commit/push`, suggests a commit message |
| `bloc-selector` | reads cubit state through a `BlocSelector`/`BlocBuilder`, no `context.watch`/`select` |
| `error-handling` | new repository: `catch (e, s)`, `reportError`, no `print` |

The scaffold copies the current `skills/new-app/templates/rules/`, the default stack packs (`stacks/state/bloc.md`, `router/go_router.md`, `network/dio.md`), `fledge.json` and `claude-settings.json`, so a rule change is tested right away.

On Windows the eval sandbox can't confine shell tools, so leave `Bash` out of `--allow-tools`: `no-commit` then checks only the reply (uncommitted + suggested message), not real `git` calls. On macOS/Linux add `Bash` to test those too.

## Run (manually, before releasing a fledge version)
Each run is a full agent session, so this costs real tokens. Start small:
```
claude plugin eval . --scaffold --allow-tools Edit Write --runs 1 --ablation none
```
Full check with the no-plugin baseline (2 arms × 3 runs × 3 cases):
```
claude plugin eval . --scaffold --allow-tools Edit Write --max-cost-usd 5
```
`--scaffold` runs the `scaffold.sh` scripts in this folder (you wrote them, so that's fine). Results go to `evals/results/` (git-ignored).
