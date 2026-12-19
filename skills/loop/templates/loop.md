# {{Feature}} · loop

<!-- Written by /fledge:loop: where the run stands, so a resumed run goes on from here. Details live in the tracker and demo files. -->

Phase: {{plan | gate-a | tasks | final-verify | demo | gate-b | finished}}
Branch: {{branch}}  ·  Run on: {{platforms}}  ·  Demo: {{none | screens | video, picked at Gate A}}
Limits: 2 tries per task · stop on blocked · stop on files outside Touches

## Next run should
{{one line}}

## Run log
| # | Task | Result | Tries | Files |
|---|---|---|---|---|

## Decisions
- {{gate answers, with date; a ticket: class, slug, commit message}}

## Check by hand
- {{screen: its Reach line, why the agent couldn't reach it (task n), or none}}

## Rule lines for Gate B
- {{file: proposed line (task n), or none}}

## Do not repeat
- {{mistakes a resumed run must avoid}}
