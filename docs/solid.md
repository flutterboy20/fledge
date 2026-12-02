# SOLID in fledge

fledge never asks the agent to "apply SOLID". It writes the principles into concrete rules, core code and checks, so an app built with fledge follows them by default. This page maps each principle to where it lives, the problem it solves in a Flutter app, how it is enforced, and how to extend it.

Paths starting with `lib/` are in every app `new-app` creates (templates in [`skills/new-app/templates/`](../skills/new-app/templates/)). Rule files are the app's `.claude/rules/` (templates in [`templates/rules/`](../skills/new-app/templates/rules/) and [`templates/stacks/`](../skills/new-app/templates/stacks/)).

How it is enforced, from strongest to weakest:
- **Hook**: the post-edit rule check (`hooks/lib/checks.dart`) blocks the edit. `dart hooks/check.dart --list` shows every check.
- **Reviewer**: the `flutter-reviewer` agent's "Design" checklist flags it in review.
- **Rule**: a line in `.claude/rules/` the agent follows while writing code.

---

## S: Single Responsibility

> A class has one reason to change.

**Problem it solves.** A cubit that also calls Dio, parses JSON and builds error text changes whenever the API, the UI copy or the flow changes. It can't be tested without the network, and every bug fix touches everything.

| Piece | Its one job | Enforced by |
|---|---|---|
| `data/<f>_repository.dart` | Talk to the API, return `Result<T>` | Rule (`architecture.md`), reviewer |
| `cubit/<name>_cubit.dart` | Turn user intent into states. No `BuildContext`, no navigation, no JSON | Rule (`state.md`), reviewer |
| `view/<name>_page.dart` vs `<name>_view.dart` | The page wires up state and is the route target; the view only builds UI from state | Rule (`architecture.md` › UI) |
| `createDio` (`lib/core/network/dio_client.dart`) | The only place that builds the HTTP client | Hook (`Dio()` outside the network folder) |
| `guard()` (`lib/core/network/api_guard.dart`) | The only place that maps network errors to `AppFailure` | Rule (`network.md`) |
| `reportError()` (`lib/core/debug/error_reporter.dart`) | The only place that talks to the crash SDK | Rule (`errors.md`), reviewer |
| `SafeRun` (`lib/core/state/safe_run.dart`) | Make sure a thrown error ends in a failure state | Rule (`state.md` › Errors), reviewer |
| `AppFailureMessage.localized` (`lib/core/widgets/failure_message.dart`) | Turn a failure into user text (`message` stays for logs) | Rule (`architecture.md` › Widgets) |
| Widgets | One cubit per screen concern; extract a widget class past ~80 lines of `build` | Rule (`state.md`, `architecture.md`), reviewer |

The plugin follows it too: one skill per job (`plan-feature` plans, `next-task` builds, `verify` checks, `debrief` reports), and the hooks are split by event (`post_edit.dart`, `stop_gate.dart`, `session_start.dart`) over a shared `hooks/lib/`.

**Extend it.** A new concern gets a new piece with one job, not another method on an existing one: caching goes in a repository or a cache class, not in the cubit; a second screen concern gets its own cubit.

---

## O: Open/Closed

> Add behavior by adding code, not by editing code that already works.

**Problem it solves.** Every new cross-cutting need (auth headers, logging, fake data, retries) edited every repository. Each edit risked breaking features that already shipped.

| Seam | Add without touching existing code |
|---|---|
| Dio interceptor chain (`createDio`) | `AuthInterceptor`, `PrettyDioLogger` and `MockApiInterceptor` are added to the chain; no repository knows they exist. A retry or caching interceptor is one more line in the list |
| `Result<T>` + `guard()` | A new repository method is `guard(() async { ... })`; error mapping, logging and reporting come for free |
| `SafeRun` mixin | A new cubit gets crash safety by adding `with SafeRun<XState>` |
| `ErrorView` / `EmptyView` / `AppNetworkImage` | New screens reuse them through parameters (`failure`, `onRetry`, `message`, `icon`) |
| get_it (`lib/core/di/injection.dart`) | A new feature adds one registration line |
| **Plugin:** stack packs (`templates/stacks/`) | A new state library is a new pack file. The skills, `errors.md` and `testing.md` point to section names (`state.md` › Errors), so they don't change |
| **Plugin:** rule checks (`hooks/lib/checks.dart`) | A new check is one more `Rule(...)` in the `rules` list. An app switches any check off with `"checksOff"` in `.claude/fledge.json`, without editing the plugin |
| **Plugin:** app-owned sections | Text between `<!-- fledge:app -->` markers belongs to the app; `doctor` updates the rest of a rule file and never overwrites it |

**Extend it.** Feature-specific behavior goes at a seam (a new interceptor, a parameter, a wrapper in the feature), never as an `if (feature == ...)` in `lib/core/`. The reviewer flags core code edited for one feature's sake.

---

## L: Liskov Substitution

> Any subtype can stand in for its parent without the caller noticing.

**Problem it solves.** If a fake repository or a mocked API behaves differently from the real one, tests pass and the app breaks, or the UI must special-case "the mock".

- **`AppFailure` subtypes** (`NetworkFailure`, `TimeoutFailure`, `UnauthorizedFailure`, `ServerFailure`, `UnknownFailure`): any one can go wherever an `AppFailure` is expected. `ErrorView` and the failure state handle them all.
- **`Success` / `Failure`**: both are `Result<T>`; cubits `switch` on them without knowing who produced them.
- **`MockApiInterceptor`** replaces the real backend with JSON fixtures shaped like the real response. Repositories, `guard()` and the UI run unchanged; turn the flag off and the real API takes over.
- **Test doubles**: a mocktail mock of the repository stands in for the real one in `bloc_test`; a `MockCubit` stands in for the cubit in widget tests.
- **Interceptors**: `AuthInterceptor` extends `QueuedInterceptor` and always finishes through the handler (`next` / `resolve`), so the chain behaves the same with or without it.
- **Plugin:** every stack pack has the same required sections (`## Reading state in the UI`, `## Errors`, `## Tests`; see `stacks/README.md`), so a Riverpod app can replace the Bloc pack without breaking the skills that point to them. `doctor` checks that custom packs keep those sections.

**Extend it.** A new implementation keeps its parent's contract: a repository returns `Result<T>` and never throws to the UI; an interceptor always calls the handler; a fake returns the same shapes as the real thing. The reviewer flags overrides that break the contract.

---

## I: Interface Segregation

> Don't make a client depend on methods it doesn't use.

**Problem it solves.** A widget that receives the whole service locator, or a class that needs a huge "AuthService" just to read a token, is hard to test and rebuilds or breaks when unrelated parts change.

- **`TokenRefresher`** (`lib/core/network/auth_interceptor.dart`) is a single function type. The interceptor needs only "exchange this refresh token", not the auth feature.
- **`TokenStorage`** has four methods: read access, read refresh, save, clear.
- **View vs page**: the view gets the state it renders, not the DI container. It is testable with a `MockCubit` and no get_it.
- **`BlocSelector` by default**: a widget subscribes to one value, not the whole state (`state.md` › Reading state in the UI, hook-checked).
- **Path-scoped rules**: each rule file loads only for the folders it applies to (`paths:` front matter), so the agent sees only the rules relevant to the file it is editing.
- **Plugin:** a `Rule` in the rule checks is a few small fields (`pattern`, `message`, `enabled`, `appliesTo`), not a base class with many methods to override.

**Extend it.** Pass the smallest thing a client needs: a value, a callback or a small type. Don't pass a whole service or `getIt`. The reviewer flags this.

---

## D: Dependency Inversion

> High-level code depends on what it needs, not on how that need is met.

**Problem it solves.** A cubit that builds its own repository (`AuthRepository()`) or pulls it from `GetIt` inside can't be tested with a fake and is tied to one way of getting data.

What fledge does:
- **Constructor injection everywhere.** Cubits receive repositories through the constructor and never call `GetIt` inside (`state.md` › Rules; the reviewer flags a service locator in a state holder).
- **One composition root.** `lib/core/di/injection.dart` wires up everything; pages create cubits with `BlocProvider(create: (_) => XCubit(getIt()))`.
- **Core depends on abstractions the feature provides.** `AuthInterceptor` depends on the `TokenRefresher` function type and an `onSessionExpired` callback; the auth feature plugs in the real ones. Core never imports a feature.
- **Features depend on fledge's seams, not vendors.** Features call `reportError()`, never Crashlytics/Sentry/Datadog; `guard()`, never raw `DioException`. Switching the crash tool edits one function (`_send`).

What it deliberately doesn't do (yet), and why: see *Trade-offs* below.

**Extend it: from a concrete to an abstract repository.** When a second real implementation arrives (`architecture.md` › Boundaries):
1. `lib/features/<f>/domain/<f>_repository.dart`: `abstract interface class XRepository` with the same `Future<Result<T>>` methods.
2. The existing class becomes `RemoteXRepository implements XRepository` in `data/`; the new one sits next to it (`CachedXRepository`, `LocalXRepository`).
3. `injection.dart`: `getIt.registerLazySingleton<XRepository>(() => ...)` picks the implementation (by flavor, platform or setting).
4. Cubits change only their field type to `XRepository`. Their tests don't change: mocktail mocks the abstract type the same way.

---

## Trade-offs (the interview questions)

**"Where are the repository interfaces?"** fledge injects concrete repositories and adds an abstract one only when a second real implementation exists (`principles.md` 2: "no interface with one implementation"; `architecture.md` › Boundaries). The usual reason for an interface, mocking in tests, doesn't apply because mocktail mocks concrete classes. So cubits keep the testability DIP gives, and there's no file that only mirrors another. The upgrade path is mechanical (the four steps above) and touches no cubit logic. This is YAGNI and DIP balanced, not DIP forgotten.

**Sealed `AppFailure` and `Result` vs Open/Closed.** They are closed on purpose. Adding a failure type means updating the exhaustive `switch` statements that handle failures (such as `localized()`), and the compiler lists every one of them. A new failure can't silently show the wrong message. (`guard()`'s `_isUnexpected` has a default branch, so check it by hand.) Exhaustiveness is worth more here than open extension.

**Global `reportError()` / `appLog()` / `getIt`.** These are top-level functions, not injected services, so a class can't receive a different logger. That's accepted because each is the single seam to its concern (one file to change the crash vendor), they are no-ops or log-only in debug and tests (`kDebugMode`), and injecting a logger into every class would add constructor noise everywhere. If an app needs swappable reporting per test, wrap them in a small `ErrorReporter` class registered in get_it.

**Repositories depend on Dio.** The data layer is tied to Dio, but nothing above it is: cubits see only `Result<T>` and `AppFailure`. Changing the HTTP client means changing repositories and `guard()`, never cubits or views. Existing apps on `http` get the same shape from the `network/http.md` pack.

---

## Showing it in a fledge app

After building a feature with `plan-feature` + `next-task`, walk through it in this order:

1. **Layers (S, D).** Open `lib/features/<f>/`: `data/` repository → `cubit/` → `view/` page + view. Show the cubit's constructor taking the repository, and the page creating it from `getIt`.
2. **Error flow (S, L).** `guard()` turns a `DioException` into an `AppFailure`; the cubit `switch`es on `Result`; the view shows `ErrorView(failure: ...)`. Any failure type works in the same slot.
3. **Swap the backend (L, O).** Run the development flavor with `"USE_MOCK_API": true`: same repository, same UI, fixture data. Turn it off: real API. No feature code changed.
4. **Add behavior without edits (O).** Point to the interceptor list in `createDio`, or add a new check to `checks.dart` / switch one off with `checksOff`.
5. **Tests (D, I).** `bloc_test` with a mocked repository; a widget test pumping the view with a `MockCubit`, with no DI.
6. **Enforcement.** `dart <fledge>/hooks/check.dart --list` for the hook checks, the `flutter-reviewer` "Design" checklist, and the rule files in `.claude/rules/`.
7. **Trade-offs.** Close with the section above: where fledge chooses simplicity over textbook SOLID, and the upgrade path for each.
