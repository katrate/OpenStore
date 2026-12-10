import 'package:material_ui/material_ui.dart';

import '../../models/item_detail.dart';
import '../../models/release_info.dart';
import '../../services/platform_info.dart';
import '../../widgets/category_style.dart';
import '../../widgets/install_button.dart';
import '../../widgets/network_image_view.dart';
import '../../widgets/pills.dart';
import '../../widgets/screenshot_carousel.dart';

/// Gallery, identity, stats, primary action and release metadata for an
/// item detail page.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.detail,
    required this.action,
    this.progress,
    this.syncFolder,
    this.onPrimaryPressed,
    this.onRemove,
    this.onOpenGithub,
  });

  final ItemDetail detail;
  final InstallAction action;
  final double? progress;
  final String? syncFolder;
  final VoidCallback? onPrimaryPressed;
  final VoidCallback? onRemove;
  final VoidCallback? onOpenGithub;

  void _openScreenshot(BuildContext context, int index) {
    if (detail.screenshots.isEmpty) return;
    ScreenshotViewer.open(
      context,
      screenshots: detail.screenshots,
      index: index,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = CategoryStyle.color(detail.category);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (detail.screenshots.isNotEmpty) ...<Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ScreenshotCarousel(
              screenshots: detail.screenshots,
              onOpen: (int index) => _openScreenshot(context, index),
            ),
          ),
          const SizedBox(height: 18),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppLogo(url: detail.logo, size: 64, radius: 16),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      detail.name,
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      <String>[
                        if (detail.author != null) detail.author!,
                        if (detail.github != null)
                          Uri.tryParse(detail.github!)?.host ?? 'github.com',
                      ].join(' • '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        StarPill(stars: detail.stars, compact: true),
                        DownloadCountPill(
                          count: detail.downloadCount,
                          compact: true,
                        ),
                        CategoryBadge(
                          label: CategoryStyle.label(detail.category),
                          color: accent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InstallButton(
            action: action,
            progress: progress,
            onPressed: onPrimaryPressed,
          ),
        ),
        if (syncFolder != null) ...<Widget>[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.folder_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      syncFolder!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onOpenGithub,
                  icon: const Icon(Icons.code_rounded, size: 18),
                  label: const Text('View on GitHub'),
                ),
              ),
              if (onRemove != null) ...<Widget>[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Remove'),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _ReleaseCard(detail: detail),
        ),
      ],
    );
  }
}

class _ReleaseCard extends StatelessWidget {
  const _ReleaseCard({required this.detail});

  final ItemDetail detail;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final List<String> platforms = detail.release.availablePlatforms;
    final ReleaseInfo? current = detail.releaseFor(PlatformInfo.current);
    final String? packageSize = current?.size;
    final String updated = _prettyDate(detail.publishedAt);
    final String platformState =
        '${PlatformInfo.label(PlatformInfo.current)}'
        '${current == null ? ' · source only' : ' · ready'}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerTheme.color ?? Colors.transparent),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Release information', style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          if (platforms.isEmpty)
            Text(
              'No platform releases — file-based content installed via sync.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final String platform in platforms)
                  CategoryBadge(
                    label: PlatformInfo.label(platform),
                    color: platform == PlatformInfo.current
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                if (detail.release.linuxFormats.isNotEmpty)
                  CategoryBadge(
                    label: detail.release.linuxFormats.join(' · '),
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
              ],
            ),
          const SizedBox(height: 12),
          _MetaRow(
            label: 'Version',
            value: detail.latestVersion ?? '—',
          ),
          if (packageSize != null)
            _MetaRow(label: 'Package size', value: packageSize),
          _MetaRow(label: 'Updated', value: updated),
          _MetaRow(label: 'Platform here', value: platformState),
        ],
      ),
    );
  }

  static String _prettyDate(String? iso) {
    final DateTime? date = DateTime.tryParse(iso ?? '');
    if (date == null) return iso ?? '—';
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
