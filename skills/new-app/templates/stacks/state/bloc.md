---
paths:
  - "lib/**/cubit/**"
  - "lib/**/bloc/**"
  - "lib/**/view/**"
  - "test/**/cubit/**"
  - "test/**/bloc/**"
  - "test/**/view/**"
---
<!-- fledge:pack state/bloc -->

# State management (Cubit / Bloc)

## Cubit by default
Use a **Cubit** unless one of these is true, then use a **Bloc**:
- needs event transformers (debounced search, `droppable`, `restartable`, `sequential`)
- many inputs feed one state stream and ordering matters
- you need a traceable event log for the feature

Write the reason in a one-line comment above any Bloc class.

## States
```dart
@freezed
sealed class LoginState with _$LoginState {
  const factory LoginState.initial() = LoginInitial;
  const factory LoginState.loading() = LoginLoading;
  const factory LoginState.success(User user) = LoginSuccess;
  const factory LoginState.failure(AppFailure failure) = LoginFailure;
}
```
- Sealed freezed unions for flow states (initial/loading/success/failure).
- Single freezed data class with `copyWith` for form-like states (many fields edited over time).

## Rules
- Cubits receive repositories through the constructor. Never call `GetIt` inside a cubit.
- No `BuildContext`, widgets, or navigation inside cubits. The view reacts with `BlocListener`.
- Handle `Result` with `switch`; map `Failure` to a failure state. No try/catch around repository calls (they already return `Result`; see `errors.md`).
- Each public method logs with `appLog('[XCubit.method] ...')` on start and on its failure branch.
- Check `isClosed` before emitting after an `await` in long-running methods.
- One cubit per screen concern. Don't build a "god cubit" for a whole feature.
- The page (`XPage`) creates the cubit with `BlocProvider`; the view (`XView`) builds UI from state and is testable without DI.

## Reading state in the UI
Wrap, don't assign: wrap the smallest subtree that needs the state in a bloc widget. Don't pull state into local variables at the top of `build`.
- `BlocProvider` in the page (`MultiBlocProvider` for several). `BlocSelector` for one value (a flag, a count, a field): the default choice. `BlocBuilder` + `buildWhen` when the subtree switches on the whole sealed state. `BlocListener` + `listenWhen` for side effects only (navigation, snackbars, dialogs). `BlocConsumer` when one subtree needs both. `MultiBlocListener` instead of nesting listeners.
- Use Dart 3 `switch` on sealed states in `BlocBuilder`. No `if (state is ...)` chains.
- Not in `build`: `final state = context.watch<XCubit>().state;`, `final x = context.select(...)`, `final y = context.read<XCubit>().state.y;`. They rebuild the whole widget and hide what depends on what (hook-checked).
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

## Errors
- Every async public cubit method runs its body in `safeRun('[XCubit.method]', onError: XState.failure, () async { ... })` from `core/state/safe_run.dart` (`with SafeRun<XState>` on the cubit). A Cubit doesn't catch what its methods throw, so without it a bad cast or `!` on null leaves the screen stuck on loading.
- A Bloc does catch errors in `on<Event>` handlers (they reach `AppBlocObserver.onError`, which reports them), but its state doesn't change: catch in the handler and emit the failure state.

## Tests
- Cubit / bloc: `bloc_test` (`blocTest`) with a `mocktail`-mocked repository; assert the exact sequence of states for each public method. Name: `emits [loading, success] when login succeeds`.
- Widget: pump the view with a `MockCubit` (from `bloc_test`) provided by `BlocProvider.value`; `whenListen` / `when(() => cubit.state)` for each state; verify taps call the right cubit method.
