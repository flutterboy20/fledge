# Stack packs

One rule file per stack choice. `new-app`, `adapt` and `doctor` build an app's `.claude/rules/` from:

- `../rules/*.md`: the same for every stack (principles, architecture, errors, testing, packages), copied as is.
- one pack per area, picked by `.claude/fledge.json` (see `profile.md`):

| Area | Becomes | Packs |
|---|---|---|
| `state` | `.claude/rules/state.md` | `state/bloc.md` (default), `riverpod.md`, `provider.md`, `getx.md` |
| `router` | `.claude/rules/routing.md` | `router/go_router.md` (default), `auto_route.md`, `navigator.md` |
| `network` | `.claude/rules/network.md` | `network/dio.md` (default), `http.md` |

No pack for the app's choice (MobX, beamer, chopper, GraphQL, a home-grown pattern)? `adapt` writes that rule file from the app's own code instead and marks it `<!-- fledge:pack <area>/custom -->`.

## Pack format
- Front matter `paths:` with fledge's default folders. When copying, replace them with the app's folders from `dirs` in the profile.
- Second line: `<!-- fledge:pack <area>/<name> -->`. `doctor` reads it to know which pack to compare against. Keep it in the app's copy.
- Sections the rest of fledge points to by name: `## Reading state in the UI`, `## Errors`, `## Tests` (state packs); `## Errors`, `## Tests` (network packs); `## Errors` (router packs). Every pack has them, so `errors.md`, `testing.md` and the skills can say "see `state.md` › Tests" for any stack.
- Names of fledge core pieces (`guard`, `Result`, `AppFailure`, `safeRun`, `appLog`, `reportError`, `AppNetworkImage`) are fledge's defaults. When the app has its own equivalent (an `Either` from fpdart, its own `ApiException` mapper, a `Logger` service), `adapt` rewrites those names to the app's class and file and keeps the rule's intent.

## Project-owned sections
Text between `<!-- fledge:app -->` and `<!-- /fledge:app -->` belongs to the app (its layout, its core pieces). `doctor` never syncs it. Lines the Learn step added are also the app's.
