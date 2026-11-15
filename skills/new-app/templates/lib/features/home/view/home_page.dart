import 'package:flutter/material.dart';
import 'package:{{PACKAGE}}/l10n/l10n.dart';

/// Placeholder first screen. Replace it with your first real feature.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const path = '/';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.homeTitle)),
      body: Center(child: Text(l10n.homeWelcome)),
    );
  }
}
