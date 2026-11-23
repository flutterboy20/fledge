---
paths:
  - "lib/**/providers/**"
  - "lib/**/notifiers/**"
  - "lib/**/view/**"
  - "test/**/providers/**"
  - "test/**/notifiers/**"
  - "test/**/view/**"
---
<!-- fledge:pack state/riverpod -->

# State management (Riverpod)

## Which provider
Follow the app's style: code generation (`@riverpod`) or hand-written providers. Don't mix in one feature.
- Data loaded once or on demand: `FutureProvider` / `@riverpod Future<T> foo(Ref ref)`.
- State that changes through user actions: a `Notifier` (sync) or `AsyncNotifier` (loads first). No `StateNotifier`, `StateProvider` or `ChangeNotifierProvider` in new code (legacy APIs).
- Repositories and services are plain providers. Notifiers get them with `ref.watch(xRepositoryProvider)` in `build` and `ref.read(...)` inside methods. Never call `GetIt` inside a notifier.

## States
- Async flows: `AsyncValue<T>` is the loading/error/data union; don't hand-roll one next to it.
- Form-like state: one freezed data class with `copyWith` (or the app's model style).

## Rules
- No `BuildContext`, widgets or navigation inside notifiers. The UI reacts with `ref.listen`.
- Each public method logs with `appLog('[XNotifier.method] ...')` on start and on its failure branch.
- After an `await`, check `ref.mounted` (Riverpod 3) before setting `state` in long-running methods.
- `autoDispose` (the codegen default) for screen state; `keepAlive` only with a one-line reason.
- One notifier per screen concern. No "god notifier" for a whole feature.

## Reading state in the UI
Wrap, don't assign: watch in the smallest widget that needs the value.
- A `ConsumerWidget` per screen part, or a `Consumer(builder: ...)` around the subtree. Don't `ref.watch` everything at the top of a big page `build`.
- One value: `ref.watch(xProvider.select((s) => s.field))`, the default choice (like `BlocSelector`).
- Whole async state: `switch (ref.watch(xProvider)) { AsyncData(:final value) => ..., AsyncError(:final error) => ..., _ => loading }`.
- Side effects (navigation, snackbars, dialogs): `ref.listen(xProvider, (prev, next) { ... })` in `build`.
- Callbacks: `ref.read(xProvider.notifier).method()`. Never `ref.watch` inside a callback (hook-checked), and never `ref.read` to show a value in `build` (it won't rebuild).
```dart
Consumer(
  builder: (context, ref, _) {
    final isLoading = ref.watch(loginProvider.select((s) => s.isLoading));
    return FilledButton(
      key: const Key('login_submit'),
      onPressed: isLoading ? null : () => ref.read(loginProvider.notifier).submit(),
      child: Text(context.l10n.loginSubmit),
    );
  },
)
```

## Errors
- `AsyncNotifier.build` / `FutureProvider` errors become `AsyncError` by themselves; the UI shows the error state with retry (`ref.invalidate(xProvider)`).
- Methods that set async state: `state = const AsyncLoading(); state = await AsyncValue.guard(() async { ... });`. `guard` catches, so report unexpected failures inside it (`reportError`) before rethrowing, or the crash tool never hears about them.
- Sync `Notifier` methods that can throw: try/catch at the boundary and set a failure field; never leave the screen half-updated.
- A `ProviderObserver` registered on the root `ProviderScope` reports `providerDidFail` through `reportError`. Don't report the same error twice.

## Tests
- Notifiers and providers: a `ProviderContainer` with `overrides: [xRepositoryProvider.overrideWithValue(mockRepo)]` (`mocktail` mock), `addTearDown(container.dispose)`. Listen with `container.listen(provider, listener.call, fireImmediately: true)` and verify the exact sequence of states (`AsyncLoading` → `AsyncData`). Name: `emits [loading, data] when login succeeds`.
- Widget: pump under `ProviderScope(overrides: [...])` with fake notifiers or overridden providers for each state; verify taps call the right notifier method.
