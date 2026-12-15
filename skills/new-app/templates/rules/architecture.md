# Architecture

Stack and folders for this app: `.claude/fledge.json`. State, routing and network rules: `state.md`, `routing.md`, `network.md`.

## Layout
<!-- fledge:app -->
```
lib/features/<feature>/
  data/
    models/<name>.dart          # freezed + json_serializable DTOs
    <feature>_repository.dart   # talks to Dio, returns Result<T>
  cubit/                        # or bloc/ when Bloc is justified
    <name>_cubit.dart
    <name>_state.dart           # part of the cubit file
  view/
    <name>_page.dart            # provides the cubit (BlocProvider), route target
    <name>_view.dart            # pure UI, reads state, testable without DI
    widgets/                    # widgets used only by this feature
```
- Two layers: data + presentation. Add a `domain/` layer only when logic is shared by several cubits.

## Core
- `core/network/`: `createDio` is the only place that creates Dio. Interceptors and `guard` live here.
- `core/result/`: `Result<T>` (`Success` / `Failure`) and `AppFailure`. Repositories never throw to the UI.
- `core/di/injection.dart`: get_it registrations. Repositories are lazy singletons; cubits are created in pages, not in get_it.
- `core/router/app_router.dart`: the `GoRouter` (`routing.md`).
- `core/state/safe_run.dart`: the `SafeRun` mixin every cubit uses for its async methods (`state.md`).
- `core/debug/`: `appLog`, breadcrumbs, `reportError` and `setCrashContext` (`errors.md`).
- `core/env/env.dart`: values from `--dart-define-from-file`. Never put secrets there (they ship inside the app).

## Models
- All models and states use **freezed**. JSON models add `json_serializable` (`fromJson`/`toJson`).
<!-- /fledge:app -->

## Boundaries
- Repositories are concrete classes, passed to state holders through the constructor. Add an abstract repository only when a second real implementation exists or the task adds one (offline cache, local-first storage, a second backend, a platform-specific source). Tests and "maybe later" don't count: mocktail mocks concrete classes.
- When that happens: `abstract interface class XRepository` in the feature's `domain/` folder, with the same `Result<T>` methods; the implementations stay in `data/` (`RemoteXRepository implements XRepository`, `CachedXRepository`); DI registers the abstract type (`registerLazySingleton<XRepository>(...)`) and picks the implementation; state holders depend on `XRepository`. No other change to state holders or their tests.
- Core never imports a feature. When core needs something only a feature can provide (refreshing tokens, what to do when a session expires), core declares a small function type or callback and the feature plugs it in (example: fledge's `AuthInterceptor.refresher`).
- Feature-specific behavior goes at a seam (a new interceptor, a widget parameter, a wrapper in the feature), never as a feature-specific branch in the shared/core folder.
- A feature never imports another feature's data or state code. Shared code moves to the shared/core folder.
- Generated files (`*.freezed.dart`, `*.g.dart`, `*.gr.dart`, `*.config.dart`) are never edited by hand. Run `fvm dart run build_runner build -d`.

## UI
- Page/View split: the page wires up state (and is the route target); the view builds UI from state and is testable without DI.
- Read state by wrapping the smallest subtree, not with locals at the top of `build` (`state.md` › Reading state in the UI).

### Widgets
- Every screen that loads data handles four states: loading, empty, error, success. Use `ErrorView(failure:, onRetry:)` and `EmptyView()` from `core/widgets/`; show failures with `failure.localized(context.l10n)`, never `failure.message` (that one is for logs).
- Strings through l10n (`context.l10n`). Colors and text styles from `Theme.of(context)`, never hardcoded.
- Network images through `AppNetworkImage(url, width:, height:)` from `core/widgets/`, never `Image.network`.
- No `!` or hard `as` casts in views and state code (`errors.md` "Nothing breaks the screen").
- Keep widgets small; extract a widget class (not a method) when a build method passes ~80 lines.
- Give important interactive widgets a `ValueKey` (`Key('login_submit')`) so agents and tests can target them reliably. Icon-only buttons need a key or a `tooltip`: Marionette drops icon glyphs, so they list with no text.
- Marionette (debug only) lets the agent drive the app. Material widgets work as is (from `material_ui`, only with `marionette_material` and `.withMaterialUi()` in `bootstrap.dart`); a custom tappable or input widget must be registered in the Marionette configuration (see marionette.leancode.co/docs/configure) or the agent can't see it.
