import 'package:material_ui/material_ui.dart';

import '../models/store_category.dart';

/// Presentation helpers for store categories: labels, icons and accent
/// colors used across chips, badges and the category grid.
abstract final class CategoryStyle {
  static String label(String raw) {
    final String category = StoreCategories.normalize(raw);
    return switch (category) {
      StoreCategories.app => 'Apps',
      StoreCategories.aiSkill => 'AI Skills',
      StoreCategories.cliTool => 'CLI Tools',
      StoreCategories.tools => 'Tools',
      StoreCategories.language => 'Languages',
      _ => _titleize(StoreCategories.customTypeOf(category) ?? category),
    };
  }

  static IconData icon(String raw) {
    final String category = StoreCategories.normalize(raw);
    return switch (category) {
      StoreCategories.app => Icons.apps_rounded,
      StoreCategories.aiSkill => Icons.auto_awesome_rounded,
      StoreCategories.cliTool => Icons.terminal_rounded,
      StoreCategories.tools => Icons.build_rounded,
      StoreCategories.language => Icons.code_rounded,
      _ => Icons.category_rounded,
    };
  }

  static Color color(String raw) {
    final String category = StoreCategories.normalize(raw);
    return switch (category) {
      StoreCategories.app => const Color(0xFF2E6BE6),
      StoreCategories.aiSkill => const Color(0xFF7C3AED),
      StoreCategories.cliTool => const Color(0xFF0E9F6E),
      StoreCategories.tools => const Color(0xFFD97706),
      StoreCategories.language => const Color(0xFFDB2777),
      _ => const Color(0xFF0891B2),
    };
  }

  static String _titleize(String value) {
    if (value.isEmpty) return value;
    final String spaced = value.replaceAll(RegExp(r'[-_]+'), ' ');
    return spaced
        .split(' ')
        .map((String word) =>
            word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}
