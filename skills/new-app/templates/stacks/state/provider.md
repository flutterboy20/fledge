---
paths:
  - "lib/**/providers/**"
  - "lib/**/view_models/**"
  - "lib/**/view/**"
  - "test/**/providers/**"
  - "test/**/view_models/**"
  - "test/**/view/**"
---
<!-- fledge:pack state/provider -->

# State management (Provider + ChangeNotifier)

## Shape
- One `ChangeNotifier` (view model) per screen concern. It holds state, exposes read-only getters, and changes state only through methods that end in `notifyListeners()`.
- Async flows: one status field (a small sealed class or enum: initial / loading / success / failure) plus the data, instead of several loose booleans.
- Repositories come in through the constructor. The page creates the view model with `ChangeNotifierProvider(create: ...)`; repositories are provided higher up (`Provider` / `MultiProvider`) or by the app's DI. Never call a service locator inside a view model.

## Rules
- No `BuildContext`, widgets or navigation inside view models. The UI reacts to state (a listener or a `Selector` that triggers the side effect).
- Each public method logs with `appLog('[XViewModel.method] ...')` on start and on its failure branch.
- Track disposal (`bool _disposed`, set in `dispose()`) and don't `notifyListeners()` after an `await` once disposed.
- Don't create a `ChangeNotifier` with `ChangeNotifierProvider.value`; `.value` is for an instance that already exists.

## Reading state in the UI
Wrap, don't assign: rebuild the smallest subtree that needs the value.
- One value: `Selector<XViewModel, bool>(selector: (_, vm) => vm.isLoading, builder: ...)`, the default choice.
- Several values in one subtree: `Consumer<XViewModel>` around that subtree, not around the whole page.
- `context.watch<XViewModel>()` / `context.select(...)` only in a small extracted widget whose whole `build` depends on it; never at the top of a page `build`.
- Callbacks: `context.read<XViewModel>().method()`. Never `context.watch` or `Provider.of<X>(context)` (it listens by default) inside a callback (hook-checked).
```dart
Selector<LoginViewModel, bool>(
  selector: (_, vm) => vm.isLoading,
  builder: (context, isLoading, _) => FilledButton(
    key: const Key('login_submit'),
    onPressed: isLoading ? null : () => context.read<LoginViewModel>().submit(),
    child: Text(context.l10n.loginSubmit),
  ),
)
```

## Errors
- Every async public method has a try/catch around its body (`catch (e, s)`): set the failure status, `notifyListeners()`, and `reportError` when unexpected. A throw that escapes leaves the screen stuck on loading.
- Repository results (`Result`, or the app's equivalent) are handled with `switch`; no second try/catch around a call that already can't throw.

## Tests
- View models: plain unit tests with a `mocktail`-mocked repository. Record states with `addListener` (or read getters after each `await`) and assert the exact sequence: `goes loading → success when login succeeds`.
- Widget: pump the view under `ChangeNotifierProvider<XViewModel>.value(value: fakeOrMock, ...)` for each state; verify taps call the right method.
