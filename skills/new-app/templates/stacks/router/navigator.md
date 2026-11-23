---
paths:
  - "lib/**/routes/**"
  - "lib/**/router/**"
  - "lib/**/view/**"
---
<!-- fledge:pack router/navigator -->

# Routing (Navigator)

- Follow the app's existing style: named routes (`onGenerateRoute` / `routes:` in `MaterialApp`) or `Navigator.push(MaterialPageRoute(...))`. Keep route names as constants in one place (`static const routeName = '/login';`), not string literals in widgets.
- Arguments passed by name are read with a pattern and a fallback (`if (settings.arguments case final User user)`), never a hard `as` cast.
- Navigation happens in the UI layer (a listener reacting to a state change), never inside state holders or repositories.
- `await Navigator.push` for a result, then check `context.mounted` before using `context` again.
- Use `Navigator.pushReplacement` / `pushAndRemoveUntil` after login or logout so Back doesn't return to the old screen.
- `PopScope` (`canPop` + `onPopInvokedWithResult`) for screens that must confirm before leaving; `WillPopScope` is deprecated.

## Errors
- `onUnknownRoute` returns a not-found page with a way home, so a bad name or deep link never shows a blank or red screen.
- A `NavigatorObserver` on `MaterialApp` sets the current route name in crash context, so reports say which screen failed.
