---
paths:
  - "lib/core/network/**"
  - "lib/features/**/data/**"
  - "test/**/data/**"
---

# Network (Dio + own REST API)

- Get `Dio` from get_it (built once by `createDio` in `core/network/dio_client.dart`). Never `Dio()` inside a feature.
- Repositories wrap every call with `guard(() async { ... })` from `core/network/api_guard.dart`, which turns `DioException` into `Failure(AppFailure)`.
- Request and response bodies are freezed DTOs with `fromJson`/`toJson`. No raw `Map` past the repository.
- Auth: `AuthInterceptor` adds the bearer token and refreshes once on 401 (it is a `QueuedInterceptor`, so parallel 401s refresh only once). Features never touch tokens directly.
- Logging: `PrettyDioLogger` is added only in the development flavor.
- Paths are relative (`/auth/login`); the base URL comes from `Env.apiBaseUrl`.
- Pagination, retries, and caching only when a task asks for them.
- API not ready yet? Build against `MockApiInterceptor` (development flavor, `"USE_MOCK_API": true` in `env/development.json`): one fixture per endpoint in `assets/mock_api/<method>_<path>.json` (`GET /users/42` → `get_users_42.json`), shaped like the real response, plus one failure fixture to check the error state. Turn the flag off once the endpoint exists. Never ship fixtures with real user data.
