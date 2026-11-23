---
paths:
  - "lib/**/network/**"
  - "lib/**/api/**"
  - "lib/**/data/**"
  - "test/**/data/**"
---
<!-- fledge:pack network/http -->

# Network (package:http)

- One `http.Client` for the app, created in the network folder and passed in through DI or constructors, so tests can pass a `MockClient`. Never call the top-level `http.get` / `http.post` outside the network folder (hook-checked): they open a new connection each time and can't be faked.
- One API client class owns the base URL, headers (auth token, content type), timeouts (`.timeout(...)`) and status-code handling. Repositories call it, never `http` directly.
- Responses are decoded once in the API client or repository: check `statusCode`, `jsonDecode` inside a try/catch, then typed models with `fromJson`. No raw `Map` past the repository.
- Auth: the API client adds the token and handles 401 in one place (refresh once, or sign out). Features never touch tokens directly.
- Paths are relative; the base URL comes from the app's env/config.
- Pagination, retries, and caching only when a task asks for them.

## Errors
- The API client turns every failure into the app's failure type (fledge default: `Result` / `AppFailure`): `SocketException` / `ClientException` → network, `TimeoutException` → timeout, 401 → unauthorized, 5xx → server, `FormatException` → unknown. Repositories return that result; state holders `switch` on it. Report unexpected ones (5xx, parse errors), only log expected ones.

## Tests
- Repository / API client: `MockClient` from `package:http/testing.dart` returning canned `http.Response`s; success maps to the model, each status code and exception maps to the right failure.
