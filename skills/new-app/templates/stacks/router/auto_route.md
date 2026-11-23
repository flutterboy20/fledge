---
paths:
  - "lib/**/router/**"
  - "lib/**/view/**"
  - "lib/**/pages/**"
---
<!-- fledge:pack router/auto_route -->

# Routing (auto_route)

- One `@AutoRouterConfig` router class (in the app's router folder). Pages are annotated `@RoutePage()`; after adding or changing one, run `fvm dart run build_runner build -d` and use the generated `XRoute`. Never edit `*.gr.dart`.
- Navigate with the generated routes: `context.router.push(XRoute(id: id))`, `replace`, `replaceAll` (after login), `maybePop`. No path strings in widgets (use `navigateNamed` only for deep links from outside).
- Navigation happens in the UI layer (a listener reacting to a state change), never inside state holders or repositories.
- Auth and onboarding gates are `AutoRouteGuard`s on the routes that need them (`resolver.next(true)` / redirect to the sign-in route), not checks inside pages.
- Route params are typed constructor parameters; `@PathParam` / `@QueryParam` values that can be missing are nullable with a fallback, never `!`.
- Tabs and bottom nav: `AutoTabsRouter` (or the app's existing nested router) so each tab keeps its stack.

## Errors
- Unknown paths and bad deep links land on a not-found route (a `RedirectRoute` / wildcard `'*'` to a not-found page with a way home), never a blank screen.
- Report the current route to crash context from an `AutoRouterObserver` (`didPush` / `didChangeTabRoute`), so reports say which screen failed.
