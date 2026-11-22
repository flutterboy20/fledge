# Architecture

## Feature-first layout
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
- Repositories are concrete classes. No abstract interface unless there are two real implementations (mocktail mocks concrete classes).
- A feature never imports another feature's `data/` or `cubit/`. Shared code moves to `lib/core/`.

## Core
- `core/network/`: `createDio` is the only place that creates Dio. Interceptors and `guard` live here.
- `core/result/`: `Result<T>` (`Success` / `Failure`) and `AppFailure`. Repositories never throw to the UI.
- `core/di/injection.dart`: get_it registrations. Repositories are lazy singletons; cubits are created in pages, not in get_it.
- `core/router/app_router.dart`: one `GoRouter`. Route paths as constants on each page (`static const path = '/login';`). Unknown paths go to `RouteErrorPage` (`errorBuilder`); the current route pattern is sent to crash reports.
- `core/state/safe_run.dart`: the `SafeRun` mixin every cubit uses for its async methods (`state.md`).
- `core/debug/`: `appLog`, breadcrumbs, `reportError` and `setCrashContext` (`errors.md`).
- `core/env/env.dart`: values from `--dart-define-from-file`. Never put secrets there (they ship inside the app).

## Models
- All models and states use **freezed**. JSON models add `json_serializable` (`fromJson`/`toJson`).
- Generated files (`*.freezed.dart`, `*.g.dart`) are never edited by hand. Run `fvm dart run build_runner build -d`.

## UI
- Page/View split: `XPage` creates the cubit, `XView` builds UI from state.
- Use Dart 3 `switch` on sealed states in `BlocBuilder`. No `if (state is ...)` chains.

### Reading state: wrap, don't assign
Wrap the smallest subtree that needs the state in a bloc widget. Don't pull state into local variables at the top of `build`.
- `BlocProvider` in the page (`MultiBlocProvider` for several). `BlocSelector` for one value (a flag, a count, a field): the default choice. `BlocBuilder` + `buildWhen` when the subtree switches on the whole sealed state. `BlocListener` + `listenWhen` for side effects only (navigation, snackbars, dialogs). `BlocConsumer` when one subtree needs both. `MultiBlocListener` instead of nesting listeners.
- Not in `build`: `final state = context.watch<XCubit>().state;`, `final x = context.select(...)`, `final y = context.read<XCubit>().state.y;`. They rebuild the whole widget and hide what depends on what.
- Fine: `context.read<XCubit>().method()` inside callbacks (calls, not state reads); `context.l10n` / `Theme.of(context)` locals.
- A state local in `build` only when really required (for example a value the framework needs outside any widget slot). Add a one-line comment saying why.
```dart
BlocSelector<LoginCubit, LoginState, bool>(
  selector: (state) => state is LoginLoading,
  builder: (context, isLoading) => FilledButton(
    key: const Key('login_submit'),
    onPressed: isLoading ? null : () => context.read<LoginCubit>().submit(),
    child: Text(context.l10n.loginSubmit),
  ),
)
```

### Widgets
- Every screen that loads data handles four states: loading, empty, error, success. Use `ErrorView(failure:, onRetry:)` and `EmptyView()` from `core/widgets/`; show failures with `failure.localized(context.l10n)`, never `failure.message` (that one is for logs).
- Strings through l10n (`context.l10n`). Colors and text styles from `Theme.of(context)`, never hardcoded.
- Network images through `AppNetworkImage(url, width:, height:)` from `core/widgets/`, never `Image.network`.
- No `!` or hard `as` casts in views and cubits (`errors.md` "Nothing breaks the screen").
- Keep widgets small; extract a widget class (not a method) when a build method passes ~80 lines.
- Give important interactive widgets a `ValueKey` (`Key('login_submit')`) so agents and tests can target them reliably.
- Marionette (debug only) lets the agent drive the app. Material widgets work as is; a custom tappable or input widget must be registered in the Marionette configuration (see marionette.leancode.co/docs/configure) or the agent can't see it.
