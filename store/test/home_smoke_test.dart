import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openstore/main.dart';
import 'package:openstore/services/key_value_store.dart';
import 'package:openstore/services/mock_store_repository.dart';
import 'package:openstore/state/installed_items_controller.dart';
import 'package:openstore/widgets/item_card.dart';

void main() {
  Future<InstalledItemsController> loadedInstalled() async {
    final InstalledItemsController installed =
        InstalledItemsController(InMemoryKeyValueStore());
    await installed.load();
    return installed;
  }

  testWidgets('Home renders the mock catalogue', (WidgetTester tester) async {
    final InstalledItemsController installed = await loadedInstalled();

    await tester.pumpWidget(
      OpenStoreApp(
        repository: MockStoreRepository(),
        installed: installed,
      ),
    );
    await tester.pumpAndSettle();

    // Shell + app bar.
    expect(find.text('OpenStore'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Installed'), findsOneWidget);
    expect(find.text('Search'), findsOneWidget);

    // Demo-data indicator: the mock repository reports offline.
    expect(find.text('Offline — showing demo data'), findsOneWidget);

    // Home sections above the fold.
    expect(find.text('Trending'), findsOneWidget);

    // Trending cards carry real-looking GitHub data.
    expect(find.byType(ItemCard), findsWidgets);
    expect(find.text('Code Review Skill'), findsWidgets);

    // Category chips are derived from the index.
    expect(find.text('AI Skills'), findsWidgets);

    // Rows below the fold only build once scrolled into view.
    await tester.drag(find.byType(ListView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('New & updated'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Top downloads'), findsOneWidget);

    // Back to the top so the trending cards are tappable again.
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(find.byType(ItemCard), findsWidgets);

    // Opening a listing shows its detail page.
    // Tap near the top of the card: at scroll-top its centre (y≈548 on the
    // 600px test surface) sits behind the bottom navigation bar.
    final Offset cardTap =
        tester.getTopLeft(find.byType(ItemCard).first) + const Offset(75, 60);
    await tester.tapAt(cardTap);
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('Code Review Skill'), findsWidgets);
    expect(find.text('View on GitHub'), findsWidgets);

    await tester.drag(find.text('View on GitHub'), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Release information'), findsOneWidget);
  });

  testWidgets('Installed tab starts empty and shows an empty state',
      (WidgetTester tester) async {
    final InstalledItemsController installed = await loadedInstalled();

    await tester.pumpWidget(
      OpenStoreApp(
        repository: MockStoreRepository(),
        installed: installed,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Installed'));
    await tester.pumpAndSettle();

    expect(find.text('Nothing installed yet'), findsOneWidget);
  });
}
