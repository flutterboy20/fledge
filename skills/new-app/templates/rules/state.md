---
paths:
  - "lib/**/cubit/**"
  - "lib/**/bloc/**"
  - "test/**/cubit/**"
  - "test/**/bloc/**"
---

# State management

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
- Handle `Result` with `switch`; map `Failure` to a failure state. No try/catch around repository calls (they already return `Result`; see `.claude/rules/errors.md`).
- Every async public cubit method runs its body in `safeRun('[XCubit.method]', onError: XState.failure, () async { ... })` from `core/state/safe_run.dart` (`with SafeRun<XState>` on the cubit). A Cubit doesn't catch what its methods throw, so without it a bad cast or `!` on null leaves the screen stuck on loading. A Bloc does catch errors in `on<Event>` handlers (they reach `AppBlocObserver.onError`), but its state doesn't change: catch in the handler and emit the failure state.
- Each public method logs with `appLog('[XCubit.method] ...')` on start and on its failure branch.
- Check `isClosed` before emitting after an `await` in long-running methods.
- One cubit per screen concern. Don't build a "god cubit" for a whole feature.
