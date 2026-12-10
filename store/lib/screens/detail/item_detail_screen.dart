import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/item_detail.dart';
import '../../models/listing_item.dart';
import '../../models/store_category.dart';
import '../../services/platform_info.dart';
import '../../state/installed_items_controller.dart';
import '../../state/store_controller.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/install_button.dart';
import '../../widgets/offline_banner.dart';
import 'detail_header.dart';
import 'detail_tabs.dart';
import 'folder_picker_sheet.dart';

/// Opens the detail page for [item].
Future<void> openItemDetail(BuildContext context, ListingItem item) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ItemDetailScreen(itemId: item.id, item: item),
    ),
  );
}

/// Full item page: gallery, identity, platform-aware install action,
/// release info and tabbed Readme / About / What's new.
class ItemDetailScreen extends StatefulWidget {
  const ItemDetailScreen({
    super.key,
    required this.itemId,
    this.item,
  });

  final String itemId;

  /// Seed data so the header paints before the detail payload arrives.
  final ListingItem? item;

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController =
      TabController(length: DetailTabContent.titles.length, vsync: this);

  ItemDetail? _detail;
  String? _error;
  bool _loading = true;
  double? _progress;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _tabController.addListener(_onTabChanged);
    _load();
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final StoreController store = context.read<StoreController>();
    try {
      final ItemDetail detail = await store.fetchDetail(widget.itemId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
      final String? latest = detail.latestVersion;
      if (latest != null) {
        await context
            .read<InstalledItemsController>()
            .syncLatestVersions(<String, String>{detail.id: latest});
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load this project.';
        _loading = false;
      });
    }
  }

  ItemDetail? get _displayDetail =>
      _detail ?? (widget.item == null ? null : _seedDetail(widget.item!));

  static ItemDetail _seedDetail(ListingItem item) => ItemDetail(
    id: item.id,
    name: item.name,
    category: item.category,
    github: item.github,
    logo: item.logo,
    description: item.description,
    author: item.author,
    latestVersion: item.latestVersion,
    publishedAt: item.publishedAt,
    screenshots: item.screenshots,
    tags: item.tags,
    stars: item.stars,
    downloadCount: item.downloadCount,
    release: item.release,
  );

  InstalledItemsController get _installed =>
      context.read<InstalledItemsController>();

  InstallAction _resolveAction(ItemDetail detail) {
    final InstalledEntry? entry = _installed.entryFor(detail.id);
    final String platform = PlatformInfo.current;

    if (entry != null) {
      if (entry.hasUpdate) {
        return InstallAction(
          label: StoreCategories.isSyncable(detail.category)
              ? 'Sync update'
              : 'Update',
          icon: Icons.system_update_alt_rounded,
          target: StoreCategories.isSyncable(detail.category)
              ? InstallTarget.sync
              : InstallTarget.download,
          phase: InstallPhase.updateAvailable,
        );
      }
      return const InstallAction(
        label: 'Installed',
        icon: Icons.check_circle_rounded,
        target: InstallTarget.none,
        phase: InstallPhase.installed,
      );
    }

    if (platform == 'ios') {
      return const InstallAction(
        label: 'View on GitHub',
        icon: Icons.open_in_new_rounded,
        target: InstallTarget.openGithub,
      );
    }
    if (StoreCategories.isSyncable(detail.category)) {
      return InstallAction(
        label: 'Sync',
        icon: Icons.sync_rounded,
        target: InstallTarget.sync,
      );
    }
    if (!detail.release.supports(platform)) {
      return const InstallAction(
        label: 'View on GitHub',
        icon: Icons.open_in_new_rounded,
        target: InstallTarget.openGithub,
      );
    }
    return const InstallAction(
      label: 'Install',
      icon: Icons.download_rounded,
      target: InstallTarget.download,
    );
  }

  void _onPrimaryPressed(InstallAction action) {
    switch (action.target) {
      case InstallTarget.download:
        _startInstall();
      case InstallTarget.sync:
        _chooseFolder();
      case InstallTarget.openGithub:
        _openGithub();
      case InstallTarget.none:
        _snack('Already installed — use Remove to uninstall.');
    }
  }

  Future<void> _chooseFolder() async {
    final String? folder = await FolderPickerSheet.show(
      context,
      itemName: _displayDetail?.name,
    );
    if (folder == null || !mounted) return;
    await _startInstall(syncFolder: folder);
  }

  Future<void> _startInstall({String? syncFolder}) async {
    if (_progress != null) return;
    setState(() => _progress = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 90), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final double next = (_progress ?? 0) + 0.09;
      if (next >= 1) {
        timer.cancel();
        _timer = null;
        _completeInstall(syncFolder: syncFolder);
      } else {
        setState(() => _progress = next);
      }
    });
  }

  Future<void> _completeInstall({String? syncFolder}) async {
    final ItemDetail? detail = _displayDetail;
    if (detail == null) return;

    await _installed.install(
      InstalledEntry(
        id: detail.id,
        name: detail.name,
        category: detail.category,
        logo: detail.logo,
        installedVersion: detail.latestVersion,
        latestVersion: detail.latestVersion,
        syncFolder: syncFolder,
        installedAt: DateTime.now().toIso8601String(),
        github: detail.github,
      ),
    );

    if (!mounted) return;
    setState(() => _progress = null);
    await context.read<StoreController>().trackDownload(
      itemId: detail.id,
      platform: syncFolder == null ? PlatformInfo.current : 'sync',
      version: detail.latestVersion,
    );
    if (!mounted) return;
    _snack(
      syncFolder == null
          ? '${detail.name} installed'
          : '${detail.name} synced to $syncFolder',
    );
  }

  Future<void> _remove() async {
    final ItemDetail? detail = _displayDetail;
    if (detail == null) return;
    await _installed.uninstall(detail.id);
    if (!mounted) return;
    _snack('${detail.name} removed');
  }

  Future<void> _openGithub() async {
    final String? url = _displayDetail?.github;
    final Uri? uri = url == null ? null : Uri.tryParse(url);
    if (uri == null) return;
    try {
      final bool launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) _snack('Could not open $url');
    } catch (_) {
      if (mounted) _snack('Could not open $url');
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ItemDetail? detail = _displayDetail;
    final bool showOffline = context.watch<StoreController>().isOffline;

    return Scaffold(
      appBar: AppBar(
        title: Text(detail?.name ?? 'OpenStore'),
        bottom: TabBar(
          controller: _tabController,
          onTap: (_) => setState(() {}),
          tabs: <Tab>[
            for (final String title in DetailTabContent.titles)
              Tab(text: title),
          ],
        ),
      ),
      body: _loading && detail == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && detail == null
          ? EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Something went wrong',
              message: _error,
              actionLabel: 'Retry',
              onAction: () {
                setState(() {
                  _error = null;
                  _loading = true;
                });
                _load();
              },
            )
          : detail == null
          ? const SizedBox.shrink()
          : _buildContent(context, detail, showOffline),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ItemDetail detail,
    bool showOffline,
  ) {
    final InstalledEntry? entry = _installed.entryFor(detail.id);
    final InstallAction action = _resolveAction(detail);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: <Widget>[
        if (showOffline) const OfflineBanner(visible: true),
        DetailHeader(
          detail: detail,
          action: action,
          progress: _progress,
          syncFolder: entry?.syncFolder,
          onPrimaryPressed: () => _onPrimaryPressed(action),
          onRemove: entry == null ? null : _remove,
          onOpenGithub: _openGithub,
        ),
        const SizedBox(height: 20),
        DetailTabContent(
          detail: detail,
          index: _tabController.index,
          onOpenGithub: _openGithub,
        ),
      ],
    );
  }
}
