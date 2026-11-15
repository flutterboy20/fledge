import 'package:go_router/go_router.dart';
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
final appRouter = GoRouter(
  initialLocation: HomePage.path,
  routes: [
    GoRoute(
      path: HomePage.path,
      builder: (context, state) => const HomePage(),
    ),
  ],
);
