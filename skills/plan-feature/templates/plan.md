# {{Feature}} · plan

> {{One sentence: what the user can do when this feature ships.}}

Source: {{ticket id / link, or "verbal"}}
Run on: {{android, web | any}} <!-- platforms to try, in order; build sessions pass them to scripts/device.dart -->

## Acceptance criteria
<!-- From the ticket, nearly verbatim. -->
- {{...}}

## Scope
- In: {{...}}
- Out (not now): {{...}}

## Decisions
- {{Decision}}: {{why, one line}}

## Code map
<!-- From the Explore subagent, checked. File paths only, max ~15 lines. Build sessions start here instead of searching. -->
- Touches: {{lib/features/x/...}}
- Copy patterns from: {{lib/features/y/ (repository, cubit, view, tests)}}
- Reuse: {{lib/core/widgets/error_view.dart, ...}}
- Gotchas: {{...}}

## API
<!-- Only the endpoints this feature uses. Delete if none. -->
| Method | Path | Request | Response |
|---|---|---|---|
| {{POST}} | {{/auth/login}} | {{email, password}} | {{tokens, user}} |

## Design
<!-- Only if designs were given. Delete otherwise. One block per screen. -->
- {{Screen}}: `docs/design/{{slug}}.md` ({{Figma frame link}})
  - Notes beyond the design file: {{states the design doesn't show, behavior}}

## Test plan
Types: {{unit, widget}} <!-- only what the user chose: unit · widget · golden · integration · none -->
- {{Scenario from the user}}
- {{Suggested scenario the user kept}}

## Risks / open questions
- {{...}}

## Later
<!-- Deep mode only: suggestions the user didn't pick, one line each. Delete in Quick mode. -->
- {{Idea}}: {{what it would change}}
