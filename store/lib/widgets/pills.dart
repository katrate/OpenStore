import 'package:material_ui/material_ui.dart';

/// Compact pill showing a GitHub star count.
class StarPill extends StatelessWidget {
  const StarPill({super.key, required this.stars, this.compact = false});

  final int stars;
  final bool compact;

  String get _label => stars >= 1000
      ? '${(stars / 1000).toStringAsFixed(stars >= 10000 ? 0 : 1)}k'
      : '$stars';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return _Pill(
      icon: Icons.star_rounded,
      iconColor: const Color(0xFFF5A524),
      label: _label,
      compact: compact,
      style: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface,
      ),
    );
  }
}

/// Compact pill showing a download count.
class DownloadCountPill extends StatelessWidget {
  const DownloadCountPill({
    super.key,
    required this.count,
    this.compact = false,
  });

  final int count;
  final bool compact;

  String get _label => count >= 1000
      ? '${(count / 1000).toStringAsFixed(count >= 10000 ? 0 : 1)}k'
      : '$count';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return _Pill(
      icon: Icons.download_rounded,
      iconColor: theme.colorScheme.primary,
      label: _label,
      compact: compact,
      style: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface,
      ),
    );
  }
}

/// Rounded badge naming the item's category.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.label, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = color ?? theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: accent,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Version / status chip used in the detail header.
class VersionPill extends StatelessWidget {
  const VersionPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return _Pill(
      icon: Icons.sell_rounded,
      iconColor: theme.colorScheme.onSurfaceVariant,
      label: label,
      style: theme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.style,
    this.iconColor,
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final TextStyle? style;
  final Color? iconColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: compact ? 13 : 15, color: iconColor),
          const SizedBox(width: 4),
          Text(label, style: style),
        ],
      ),
    );
  }
}
