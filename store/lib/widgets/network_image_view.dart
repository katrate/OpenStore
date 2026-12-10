import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Network image with a deterministic, on-brand placeholder while loading
/// or when the remote asset cannot be fetched.
class NetworkImageView extends StatelessWidget {
  const NetworkImageView({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.icon = Icons.image_rounded,
  });

  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Widget placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          icon,
          size: 28,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
        ),
      ),
    );

    final Widget image = url == null || url!.isEmpty
        ? placeholder
        : Image.network(
            url!,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, _, _) => placeholder,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return placeholder;
            },
          );

    if (borderRadius == null) return image;
    return ClipRRect(borderRadius: borderRadius!, child: image);
  }
}

/// Rounded app logo with fallback monogram.
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    required this.url,
    this.size = 56,
    this.radius = AppTheme.radiusMd,
  });

  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return NetworkImageView(
      url: url,
      width: size,
      height: size,
      borderRadius: BorderRadius.circular(radius),
      icon: Icons.widgets_rounded,
    );
  }
}
