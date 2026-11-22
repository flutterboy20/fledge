import 'package:flutter/material.dart';
import 'package:{{PACKAGE}}/core/debug/agent_log.dart';

/// The app's network image: a placeholder while loading and a quiet
/// broken-image box when the URL is wrong, offline or not an image. Use it
/// instead of `Image.network` (hook-checked), so a failed load never breaks
/// the layout or lands in the crash tool as a fatal framework error.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage(
    this.url, {
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.semanticLabel,
    super.key,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget box({Widget? child}) => SizedBox(
      width: width,
      height: height,
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: child,
      ),
    );
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      semanticLabel: semanticLabel,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : box(),
      errorBuilder: (context, error, stackTrace) {
        // Host only: full image URLs can carry signed tokens.
        appLog(
          '[AppNetworkImage] load failed (${Uri.tryParse(url)?.host})',
          error: error,
        );
        return box(
          child: Center(
            child: Icon(
              Icons.broken_image_outlined,
              color: colors.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}
