import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../models/item_detail.dart';
import '../../widgets/category_style.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pills.dart';

/// Tab bodies for the item detail page: Readme, About and What's new.
class DetailTabContent extends StatelessWidget {
  const DetailTabContent({
    super.key,
    required this.detail,
    required this.index,
    this.onOpenGithub,
  });

  final ItemDetail detail;

  /// 0 = Readme, 1 = About, 2 = What's new.
  final int index;
  final VoidCallback? onOpenGithub;

  static const List<String> titles = <String>[
    'Readme',
    'About',
    "What's new",
  ];

  @override
  Widget build(BuildContext context) {
    switch (index) {
      case 1:
        return _AboutTab(detail: detail, onOpenGithub: onOpenGithub);
      case 2:
        return _WhatsNewTab(detail: detail);
      case 0:
      default:
        return _ReadmeTab(detail: detail);
    }
  }
}

class _ReadmeTab extends StatelessWidget {
  const _ReadmeTab({required this.detail});

  final ItemDetail detail;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String markdown = (detail.readme?.trim().isNotEmpty ?? false)
        ? detail.readme!
        : (detail.description ?? 'No README available yet.');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: MarkdownBody(
        data: markdown,
        selectable: true,
        softLineBreak: true,
        // MarkdownStyleSheet.fromTheme() wants the legacy Flutter ThemeData;
        // we use the modern material_ui ThemeData, so build the sheet
        // explicitly and override the styles we care about.
        styleSheet: MarkdownStyleSheet().copyWith(
          a: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.primary,
            decoration: TextDecoration.underline,
          ),
          p: theme.textTheme.bodyMedium,
          h1: theme.textTheme.headlineMedium,
          h2: theme.textTheme.titleLarge,
          h3: theme.textTheme.titleMedium,
          h4: theme.textTheme.titleSmall,
          listBullet: theme.textTheme.bodyMedium,
          code: theme.textTheme.bodySmall?.copyWith(
            fontFamily: 'monospace',
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
          codeblockDecoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          blockquoteDecoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            border: Border(
              left: BorderSide(
                color: theme.colorScheme.primary,
                width: 3,
              ),
            ),
          ),
          tableBorder: TableBorder.all(
            color: theme.dividerTheme.color ?? Colors.grey,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}

class _AboutTab extends StatelessWidget {
  const _AboutTab({required this.detail, this.onOpenGithub});

  final ItemDetail detail;
  final VoidCallback? onOpenGithub;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color accent = CategoryStyle.color(detail.category);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('About this project', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            detail.description ?? 'No description provided.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.55,
            ),
          ),
          if (detail.tags.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String tag in detail.tags)
                  CategoryBadge(label: '#$tag', color: accent),
              ],
            ),
          ],
          const SizedBox(height: 20),
          Text('Details', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          _DetailTile(
            icon: CategoryStyle.icon(detail.category),
            label: 'Category',
            value: CategoryStyle.label(detail.category),
          ),
          if (detail.author != null)
            _DetailTile(
              icon: Icons.person_outline_rounded,
              label: 'Author',
              value: detail.author!,
            ),
          if (detail.github != null)
            _DetailTile(
              icon: Icons.link_rounded,
              label: 'Repository',
              value: detail.github!,
              onTap: onOpenGithub,
            ),
          _DetailTile(
            icon: Icons.star_outline_rounded,
            label: 'Stars',
            value: '${detail.stars}',
          ),
          _DetailTile(
            icon: Icons.download_outlined,
            label: 'Downloads',
            value: '${detail.downloadCount}',
          ),
          if (detail.latestVersion != null)
            _DetailTile(
              icon: Icons.sell_outlined,
              label: 'Latest version',
              value: detail.latestVersion!,
            ),
        ],
      ),
    );
  }
}

class _WhatsNewTab extends StatelessWidget {
  const _WhatsNewTab({required this.detail});

  final ItemDetail detail;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String? changelog = detail.changelog?.trim();

    if (changelog == null || changelog.isEmpty) {
      return const EmptyState(
        icon: Icons.celebration_outlined,
        title: 'No release notes yet',
        message: 'Release notes appear here once the project publishes a '
            'GitHub release.',
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (detail.latestVersion != null) ...<Widget>[
            Row(
              children: <Widget>[
                VersionPill(label: 'v${detail.latestVersion}'),
                const SizedBox(width: 8),
                Text(
                  'Latest release',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          MarkdownBody(
            data: changelog,
            selectable: true,
            styleSheet: MarkdownStyleSheet().copyWith(
              p: theme.textTheme.bodyMedium,
              h1: theme.textTheme.titleLarge,
              h2: theme.textTheme.titleMedium,
              h3: theme.textTheme.titleSmall,
              listBullet: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 10),
            SizedBox(
              width: 110,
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (onTap != null)
              Icon(
                Icons.open_in_new_rounded,
                size: 15,
                color: theme.colorScheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}
