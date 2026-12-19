---
paths:
  - "lib/core/network/**"
  - "lib/features/**/data/**"
  - "test/**/data/**"
---
<!-- fledge:pack network/dio -->

# Network (Dio + own REST API)

- Get `Dio` from DI (built once by `createDio` in `core/network/dio_client.dart`). Never `Dio()` outside the network folder (hook-checked).
- Repositories wrap every call with `guard(() async { ... })` from `core/network/api_guard.dart`, which turns `DioException` into `Failure(AppFailure)`.
- Request and response bodies are typed models with `fromJson`/`toJson`. No raw `Map` past the repository.
- Auth: `AuthInterceptor` adds the bearer token and refreshes once on 401 (it is a `QueuedInterceptor`, so parallel 401s refresh only once). Features never touch tokens directly.
- Logging: `PrettyDioLogger` is added only in the development flavor.
- Paths are relative (`/auth/login`); the base URL comes from `Env.apiBaseUrl`.
- Pagination, retries, and caching only when a task asks for them.
- API not ready yet? Build against `MockApiInterceptor` (development flavor, `"USE_MOCK_API": true` in `env/development.json`): one fixture per endpoint in `assets/mock_api/<method>_<path>.json` (`GET /users/42` → `get_users_42.json`; for any id, `get_users_id.json`: number and UUID segments fall back to `id`), shaped like the real response, plus one failure fixture to check the error state. Turn the flag off once the endpoint exists. Agents never edit the flag: their checks pass `--dart-define=USE_MOCK_API=true` for one launch when a `Reach:` line has `· data` (it beats the env file). Never ship fixtures with real user data.
- Mock scenarios: a known data set for one run (`--dart-define=MOCK_SCENARIO=orders_many`) lives next to the defaults as `assets/mock_api/<scenario>.<fixture>.json` (`orders_many.get_orders.json`); endpoints without a scenario file use the default. Add one when a plan's `Reach:` line names it. Static or local screen data never needs a scenario or the mock. A scenario that needs a signed-in user includes what the session check reads.

## Errors
- `guard()` is the try/catch for network calls: repositories return `Result<T>`, state holders `switch` on it. It reports unexpected failures (5xx, parse errors) and only logs expected ones (no network, timeout, 401, 4xx).

## Tests
- Repository: `mocktail` mock of `Dio`; success maps to the model, each `DioException` type maps to the right `AppFailure`.
