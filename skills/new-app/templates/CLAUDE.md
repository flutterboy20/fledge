# {{APP_NAME}}

{{APP_DESCRIPTION}}

Built with the **fledge** workflow. Rules live in `.claude/rules/` and load automatically.

## Stack
Flutter (pinned in `.fvmrc`) · Cubit by default, Bloc when needed · freezed + json_serializable · Dio · go_router · get_it · Crashlytics

## Commands (always through fvm)
- Run: `fvm flutter run --flavor development -t lib/main_development.dart --dart-define-from-file=env/development.json`
- Codegen: `fvm dart run build_runner build -d`
- Analyze: `fvm flutter analyze`
- Test: `fvm flutter test`
- Goldens update: `fvm flutter test --update-goldens --tags golden`

Flavors: `development`, `staging`, `production`. Each has `lib/main_<flavor>.dart` and `env/<flavor>.json`.

## App settings
<!-- Skills read these. Change them here when the app changes. -->
- Dark mode: {{DARK_MODE}}
- Large text: supported (screens must stay usable at 1.5× text scale)

## Layout
- `lib/core/`: shared infra (network, di, router, env, storage, result, theme, widgets)
- `lib/features/<feature>/`: `data/` (models, repository) · `cubit/` or `bloc/` · `view/` (page, view, widgets)
- `docs/features/<feature>/`: `<f>_plan.md`, `<f>_tasks.md`, `<f>_tracker.md`, `<f>_debrief.html`

## Workflow
- New feature: `/fledge:plan-feature <name>` → then `/fledge:next-task <name>` once per task, fresh session each time.
- Small work (bug, design tweak, enhancement): `/fledge:ticket <rough description>`.
- Feature finished: `/fledge:debrief <name>`.
- Before a release: `/fledge:store-ready`, then `/fledge:release`.

## Project notes
<!-- Facts specific to this app: API quirks, product decisions, gotchas. Keep it short. -->
