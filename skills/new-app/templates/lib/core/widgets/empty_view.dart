import 'package:flutter/material.dart';
import 'package:{{PACKAGE}}/l10n/l10n.dart';

/// Standard empty state: nothing to show yet.
class EmptyView extends StatelessWidget {
  const EmptyView({this.message, this.icon = Icons.inbox_outlined, super.key});

  final String? message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(
              message ?? context.l10n.emptyDefault,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
