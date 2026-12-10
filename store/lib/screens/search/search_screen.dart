import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/listing_item.dart';
import '../../state/store_controller.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/item_card.dart';
import '../detail/item_detail_screen.dart';

/// Live search across name, description, tags, category and author, with a
/// recent-searches stub and proper empty states.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  /// Recent searches (in-memory stub, seeded with popular queries).
  final List<String> _recent = <String>[
    'ai-skill',
    'markdown',
    'cli',
    'kanban',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) => setState(() => _query = value);

  void _submit(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _recent
        ..remove(trimmed)
        ..insert(0, trimmed);
      if (_recent.length > 8) _recent.removeLast();
    });
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void _useQuery(String value) {
    _controller.text = value;
    setState(() => _query = value);
  }

  void _clear() {
    _controller.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final StoreController store = context.watch<StoreController>();
    final ThemeData theme = Theme.of(context);
    final String needle = _query.trim().toLowerCase();
    final List<ListingItem> results = needle.isEmpty
        ? const <ListingItem>[]
        : store.search(needle);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: false,
          onChanged: _onQueryChanged,
          onSubmitted: _submit,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search projects, skills, tools…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: needle.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear',
                    onPressed: _clear,
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
      ),
      body: needle.isEmpty
          ? _buildStart(theme)
          : results.isEmpty
          ? EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matches for "${_query.trim()}"',
              message: 'Try a different keyword — search covers names, '
                  'descriptions, tags and categories.',
            )
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    '${results.length} ${results.length == 1 ? 'result' : 'results'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (final ListingItem item in results)
                  ItemRowCard(
                    item: item,
                    onTap: () => openItemDetail(context, item),
                  ),
              ],
            ),
    );
  }

  Widget _buildStart(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: <Widget>[
        if (_recent.isNotEmpty) ...<Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text('Recent searches', style: theme.textTheme.titleMedium),
              ),
              TextButton(
                onPressed: () => setState(_recent.clear),
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String term in _recent)
                ActionChip(
                  avatar: const Icon(Icons.history_rounded, size: 16),
                  label: Text(term),
                  onPressed: () => _useQuery(term),
                ),
            ],
          ),
        ],
        const SizedBox(height: 28),
        Text('Popular categories', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            ActionChip(
              label: const Text('AI Skills'),
              onPressed: () => _useQuery('ai-skill'),
            ),
            ActionChip(
              label: const Text('Apps'),
              onPressed: () => _useQuery('app'),
            ),
            ActionChip(
              label: const Text('CLI Tools'),
              onPressed: () => _useQuery('cli-tool'),
            ),
            ActionChip(
              label: const Text('Tools'),
              onPressed: () => _useQuery('tools'),
            ),
            ActionChip(
              label: const Text('Languages'),
              onPressed: () => _useQuery('language'),
            ),
          ],
        ),
        const SizedBox(height: 32),
        Text(
          'Search runs live across every project in the OpenStore index.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
