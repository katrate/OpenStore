import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/listing_item.dart';
import '../../state/store_controller.dart';
import '../../widgets/category_style.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/hero_carousel.dart';
import '../../widgets/item_card.dart';
import '../../widgets/offline_banner.dart';
import '../../widgets/section_header.dart';
import '../category/category_screen.dart';
import '../detail/item_detail_screen.dart';

/// Landing screen: featured carousel, category chips and three curated rows.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<StoreController>().load();
    });
  }

  Future<void> _refresh(StoreController store) => store.load(force: true);

  void _open(ListingItem item) => openItemDetail(context, item);

  @override
  Widget build(BuildContext context) {
    final StoreController store = context.watch<StoreController>();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: <Widget>[
            Icon(Icons.storefront_rounded),
            SizedBox(width: 10),
            Text('OpenStore'),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(store),
        child: _buildBody(context, store),
      ),
    );
  }

  Widget _buildBody(BuildContext context, StoreController store) {
    if (!store.loaded && store.loading) {
      return const _LoadingBody();
    }
    if (store.error != null && store.index.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Could not reach OpenStore',
            message: store.error,
            actionLabel: 'Retry',
            onAction: () => store.load(force: true),
          ),
        ],
      );
    }

    final ThemeData theme = Theme.of(context);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 28),
      children: <Widget>[
        OfflineBanner(visible: store.isOffline),
        const SizedBox(height: 12),
        HeroCarousel(items: store.trending, onTap: _open),
        _CategoryChips(
          categories: store.categories,
          onSelected: (String category) => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CategoryScreen(category: category),
            ),
          ),
        ),
        _ItemRow(
          title: 'Trending',
          subtitle: 'Most starred right now',
          items: store.trending,
          onOpen: _open,
          onSeeAll: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ItemListScreen(
                title: 'Trending',
                items: store.trending,
              ),
            ),
          ),
        ),
        _ItemRow(
          title: 'New & updated',
          subtitle: 'Fresh releases from GitHub',
          items: store.newAndUpdated,
          onOpen: _open,
          onSeeAll: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ItemListScreen(
                title: 'New & updated',
                items: store.newAndUpdated,
              ),
            ),
          ),
        ),
        _ItemRow(
          title: 'Top downloads',
          subtitle: 'Community favourites',
          items: store.topDownloads.take(8).toList(growable: false),
          ranked: true,
          onOpen: _open,
          onSeeAll: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ItemListScreen(
                title: 'Top downloads',
                items: store.topDownloads,
              ),
            ),
          ),
        ),
        if (store.isOffline)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Text(
              'Demo catalogue — connect the OpenStore backend to see live '
              'GitHub data.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const <Widget>[
        SizedBox(height: 260, child: Center(child: CircularProgressIndicator())),
      ],
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.categories, required this.onSelected});

  final List<String> categories;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: SizedBox(
        height: 38,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: categories.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (BuildContext context, int index) {
            final String category = categories[index];
            return ActionChip(
              avatar: Icon(
                CategoryStyle.icon(category),
                size: 16,
                color: CategoryStyle.color(category),
              ),
              label: Text(CategoryStyle.label(category)),
              onPressed: () => onSelected(category),
            );
          },
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.title,
    required this.items,
    required this.onOpen,
    this.subtitle,
    this.ranked = false,
    this.onSeeAll,
  });

  final String title;
  final String? subtitle;
  final List<ListingItem> items;
  final ValueChanged<ListingItem> onOpen;
  final bool ranked;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SectionHeader(title: title, subtitle: subtitle, onSeeAll: onSeeAll),
        SizedBox(
          height: 232,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (BuildContext context, int index) {
              final ListingItem item = items[index];
              return ItemCard(
                item: item,
                rank: ranked ? index + 1 : null,
                onTap: () => onOpen(item),
              );
            },
          ),
        ),
      ],
    );
  }
}
