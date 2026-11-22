import 'package:go_router/go_router.dart';
import 'package:{{PACKAGE}}/core/debug/error_reporter.dart';
import 'package:{{PACKAGE}}/core/router/route_error_page.dart';
import 'package:{{PACKAGE}}/features/home/view/home_page.dart';

/// The app's single router. Each page owns its path: `static const path`.
///
/// Auth guard, once an auth feature exists:
/// ```dart
/// redirect: (context, state) {
///   final loggedIn = context.read<SessionCubit>().state.isLoggedIn;
///   final atLogin = state.matchedLocation == LoginPage.path;
///   if (!loggedIn && !atLogin) return LoginPage.path;
///   if (loggedIn && atLogin) return HomePage.path;
///   return null;
/// },
/// ```
final GoRouter appRouter = GoRouter(
  initialLocation: HomePage.path,
  errorBuilder: routeErrorBuilder,
  routes: [
    GoRoute(
      path: HomePage.path,
      builder: (context, state) => const HomePage(),
    ),
  ],
)..routerDelegate.addListener(_trackRoute);

/// Crash reports carry the current route pattern (`/users/:id`, never the
/// filled-in path), so a crash says which screen it came from.
void _trackRoute() => setCrashContext(
  'route',
  appRouter.routerDelegate.currentConfiguration.fullPath,
);
