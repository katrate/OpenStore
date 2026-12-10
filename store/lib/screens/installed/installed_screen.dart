import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/listing_item.dart';
import '../../state/installed_items_controller.dart';
import '../../state/store_controller.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/network_image_view.dart';
import '../../widgets/pills.dart';
import '../detail/item_detail_screen.dart';

/// Locally registered installs and syncs, with update badges and an
/// "Update all" action.
class InstalledScreen extends StatefulWidget {
  const InstalledScreen({super.key});

  @override
  State<InstalledScreen> createState() => _InstalledScreenState();
}

class _InstalledScreenState extends State<InstalledScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshLatestVersions();
    });
  }

  Future<void> _refreshLatestVersions() async {
    final StoreController store = context.read<StoreController>();
    if (store.index.isEmpty) return;
    final Map<String, String> latest = <String, String>{
      for (final ListingItem item in store.index)
        if (item.latestVersion != null) item.id: item.latestVersion!,
    };
    await context.read<InstalledItemsController>().syncLatestVersions(latest);
  }

  Future<void> _updateAll() async {
    final InstalledItemsController controller =
        context.read<InstalledItemsController>();
    final int count = controller.updateCount;
    await controller.updateAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Updated $count projects')));
  }

  @override
  Widget build(BuildContext context) {
    final InstalledItemsController installed =
        context.watch<InstalledItemsController>();
    final ThemeData theme = Theme.of(context);
    final List<InstalledEntry> entries = installed.entries;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Installed'),
        actions: <Widget>[
          if (installed.hasUpdates)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.tonal(
                onPressed: _updateAll,
                child: Text('Update all (${installed.updateCount})'),
              ),
            ),
        ],
      ),
      body: entries.isEmpty
          ? const EmptyState(
              icon: Icons.download_outlined,
              title: 'Nothing installed yet',
              message: 'Install or sync a project and it shows up here, with '
                  'one-tap updates when a new GitHub release appears.',
            )
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: <Widget>[
                for (final InstalledEntry entry in entries)
                  _InstalledCard(
                    entry: entry,
                    theme: theme,
                    onOpen: () => _open(entry),
                    onUpdate: entry.hasUpdate
                        ? () => _update(entry)
                        : null,
                    onRemove: () => _remove(entry),
                  ),
              ],
            ),
    );
  }

  void _open(InstalledEntry entry) {
    final StoreController store = context.read<StoreController>();
    final ListingItem? item = store.itemById(entry.id);
    if (item != null) {
      openItemDetail(context, item);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${entry.name} is not in the catalogue')),
      );
  }

  Future<void> _update(InstalledEntry entry) async {
    final InstalledItemsController installed =
        context.read<InstalledItemsController>();
    await installed.markUpdated(entry.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${entry.name} updated')));
  }

  Future<void> _remove(InstalledEntry entry) async {
    final InstalledItemsController installed =
        context.read<InstalledItemsController>();
    await installed.uninstall(entry.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            entry.isSync ? '${entry.name} unsynced' : '${entry.name} removed',
          ),
        ),
      );
  }
}

class _InstalledCard extends StatelessWidget {
  const _InstalledCard({
    required this.entry,
    required this.theme,
    required this.onOpen,
    this.onUpdate,
    required this.onRemove,
  });

  final InstalledEntry entry;
  final ThemeData theme;
  final VoidCallback onOpen;
  final VoidCallback? onUpdate;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AppLogo(url: entry.logo, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                entry.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            if (entry.hasUpdate) ...<Widget>[
                              const SizedBox(width: 8),
                              const CategoryBadge(
                                label: 'Update',
                                color: Color(0xFF0E9F6E),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          <String>[
                            if (entry.installedVersion != null)
                              'v${entry.installedVersion}',
                            if (entry.latestVersion != null)
                              'latest v${entry.latestVersion}',
                            if (entry.isSync) 'synced',
                          ].join(' • '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (String value) {
                      if (value == 'update') onUpdate?.call();
                      if (value == 'remove') onRemove();
                    },
                    itemBuilder: (_) => <PopupMenuEntry<String>>[
                      if (onUpdate != null)
                        const PopupMenuItem(
                          value: 'update',
                          child: Text('Update'),
                        ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(entry.isSync ? 'Unsync' : 'Uninstall'),
                      ),
                    ],
                  ),
                ],
              ),
              if (entry.syncFolder != null) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.folder_rounded,
                        size: 15,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.syncFolder!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (onUpdate != null) ...<Widget>[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonalIcon(
                    onPressed: onUpdate,
                    icon: const Icon(Icons.system_update_alt_rounded, size: 18),
                    label: const Text('Update'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
