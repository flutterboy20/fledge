import 'package:flutter/material.dart';
import 'package:{{PACKAGE}}/core/router/app_router.dart';
import 'package:{{PACKAGE}}/core/theme/app_theme.dart';
import 'package:{{PACKAGE}}/l10n/l10n.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: appRouter,
    );
  }
}
