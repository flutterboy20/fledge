---
paths:
  - "lib/core/router/**"
  - "lib/**/view/**"
  - "test/core/router/**"
---
<!-- fledge:pack router/go_router -->

# Routing (go_router)

- One `GoRouter` in `core/router/app_router.dart`. Each page declares its path as a constant (`static const path = '/login';`) and routes use it; no path strings scattered in widgets.
- Navigate with `context.go` (replace the stack, e.g. after login) or `context.push` (on top, expects a result back). Typed `GoRouteData` routes only if the app already uses them.
- Navigation happens in the UI layer (a listener reacting to a state change), never inside state holders or repositories.
- Auth and onboarding gates live in `redirect` (top-level or per route), with `refreshListenable` tied to the auth state. A redirect returns `null` for "stay".
- Path and query params are parsed with a fallback (`int.tryParse(state.pathParameters['id'] ?? '')`); a bad value shows the error page, never a crash.
- Shell UI (bottom nav, tabs) with `StatefulShellRoute.indexedStack` so each tab keeps its stack.

## Errors
- Unknown paths and bad deep links go to `RouteErrorPage` through `errorBuilder`, with a way home.
- The current route pattern goes into crash context (`setCrashContext('route', ...)` from a router listener), so reports say which screen failed.
