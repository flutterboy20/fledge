import 'package:flutter/material.dart';
import 'package:{{PACKAGE}}/l10n/l10n.dart';

/// Shown in place of a widget whose `build` threw, in release and profile
/// builds (`bootstrap.dart` sets [errorFallbackBuilder] as
/// `ErrorWidget.builder`). One broken widget becomes a small notice and the
/// rest of the screen keeps working. Debug builds keep Flutter's red error
/// screen, so bugs stay visible while developing.
///
/// The error is already reported by `FlutterError.onError`; this only draws.
/// It can sit anywhere (a list tile, a whole page, above `MaterialApp`), so
/// it needs no ancestors and fits any size.
class ErrorFallback extends StatelessWidget {
  const ErrorFallback({super.key});

  /// Used when there are no app localizations above (error above
  /// `MaterialApp`). Matches the `errorUnknown` English text.
  static const fallbackMessage = 'Something went wrong. Try again.';

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final message = l10n?.errorUnknown ?? fallbackMessage;
    final color = Theme.of(context).colorScheme.error;
    return Directionality(
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      child: Material(
        type: MaterialType.transparency,
        child: ClipRect(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline, color: color),
                    const SizedBox(width: 8),
                    Text(message),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `ErrorWidget.builder` for release and profile builds.
Widget errorFallbackBuilder(FlutterErrorDetails details) =>
    const ErrorFallback();
