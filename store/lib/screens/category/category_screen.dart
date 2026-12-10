import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/listing_item.dart';
import '../../state/store_controller.dart';
import '../../widgets/category_style.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/item_card.dart';
import '../detail/item_detail_screen.dart';

/// Grid of every category present in the catalogue, with item counts.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final StoreController store = context.watch<StoreController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: !store.loaded && store.loading
          ? const Center(child: CircularProgressIndicator())
          : store.categories.isEmpty
          ? const EmptyState(
              icon: Icons.category_rounded,
              title: 'No categories yet',
              message: 'Once the store index loads, categories appear here.',
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 220,
                mainAxisExtent: 150,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: store.categories.length,
              itemBuilder: (BuildContext context, int index) {
                final String category = store.categories[index];
                return CategoryCard(
                  label: CategoryStyle.label(category),
                  icon: CategoryStyle.icon(category),
                  color: CategoryStyle.color(category),
                  count: store.countFor(category),
                  onTap: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => CategoryScreen(category: category),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}

/// Filtered list of every item in a single category.
class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key, required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    final StoreController store = context.watch<StoreController>();
    final List<ListingItem> items = store.byCategory(category);

    return Scaffold(
      appBar: AppBar(
        title: Text(CategoryStyle.label(category)),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${items.length}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Nothing in this category yet',
              message: 'Publish a project with a matching category to see it '
                  'here.',
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              itemBuilder: (BuildContext context, int index) {
                final ListingItem item = items[index];
                return ItemRowCard(
                  item: item,
                  onTap: () => openItemDetail(context, item),
                );
              },
            ),
    );
  }
}

/// Generic "see all" list used by the home screen sections.
class ItemListScreen extends StatelessWidget {
  const ItemListScreen({super.key, required this.title, required this.items});

  final String title;
  final List<ListingItem> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.inbox_rounded,
              title: 'Nothing to show',
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              itemBuilder: (BuildContext context, int index) {
                final ListingItem item = items[index];
                return ItemRowCard(
                  item: item,
                  rank: index + 1,
                  onTap: () => openItemDetail(context, item),
                );
              },
            ),
    );
  }
}
