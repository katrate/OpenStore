import 'package:flutter_test/flutter_test.dart';

import 'package:openstore/models/item_detail.dart';
import 'package:openstore/models/listing_item.dart';
import 'package:openstore/services/mock_store_repository.dart';

void main() {
  final MockStoreRepository repository = MockStoreRepository();

  group('MockStoreRepository', () {
    test('ships demo data for every core category', () async {
      final List<ListingItem> index = await repository.fetchIndex();
      expect(index.length, greaterThanOrEqualTo(8));

      final Set<String> categories =
          index.map((ListingItem item) => item.category).toSet();
      expect(
        categories,
        containsAll(<String>[
          'app',
          'ai-skill',
          'cli-tool',
          'tools',
          'language',
          'custom:theme',
        ]),
      );
    });

    test('filters items by category', () async {
      final List<ListingItem> aiSkills =
          await repository.fetchCategory('ai-skill');
      expect(aiSkills, hasLength(2));
      expect(
        aiSkills.every((ListingItem item) => item.category == 'ai-skill'),
        isTrue,
      );

      final List<ListingItem> languages =
          await repository.fetchCategory('language');
      expect(languages, hasLength(1));
      expect(languages.single.id, 'quillscript');

      final List<ListingItem> unknown =
          await repository.fetchCategory('does-not-exist');
      expect(unknown, isEmpty);
    });

    test('ranks trending by stars and new items by date', () async {
      final List<ListingItem> trending = await repository.fetchTrending();
      for (int i = 1; i < trending.length; i++) {
        expect(
          trending[i - 1].stars,
          greaterThanOrEqualTo(trending[i].stars),
        );
      }

      final List<ListingItem> fresh = await repository.fetchNew();
      for (int i = 1; i < fresh.length; i++) {
        expect(
          DateTime.parse(fresh[i - 1].publishedAt!).isAfter(
            DateTime.parse(fresh[i].publishedAt!),
          ),
          isTrue,
        );
      }
    });

    test('builds detail payloads with readme and platform releases',
        () async {
      final ItemDetail detail = await repository.fetchItem('kanban-desktop');
      expect(detail.id, 'kanban-desktop');
      expect(detail.readme, contains('# Kanban Desktop'));
      expect(detail.changelog, isNotNull);
      expect(detail.releases, isNotEmpty);
      expect(
        detail.releases.every(
          (release) => detail.release.supports(release.platform),
        ),
        isTrue,
      );
      expect(detail.toListingItem.id, 'kanban-desktop');

      // Sync-style items have no platform releases.
      final ItemDetail skill = await repository.fetchItem('code-review-skill');
      expect(skill.releases, isEmpty);
      expect(skill.toListingItem.isSyncable, isTrue);
    });

    test('marks itself as offline demo data', () {
      expect(repository.isOffline, isTrue);
    });
  });
}
