import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';
import 'package:{{PACKAGE}}/features/home/view/home_page.dart';
import 'package:{{PACKAGE}}/l10n/l10n.dart';

/// `GoRouter.errorBuilder`: an unknown path or a bad deep link shows this
/// page with a way home, instead of go_router's default error screen.
Widget routeErrorBuilder(BuildContext context, GoRouterState state) {
  // Path only: query strings can carry tokens. An unknown route is expected
  // (old links, typos), so it is logged, not reported.
  appLog('[router] no page for ${state.uri.path}', error: state.error);
  return const RouteErrorPage();
}

class RouteErrorPage extends StatelessWidget {
  const RouteErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.explore_off_outlined,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.errorPageNotFound,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('route_error_home'),
                onPressed: () => context.go(HomePage.path),
                child: Text(l10n.goHome),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
