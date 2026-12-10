import '../models/item_detail.dart';
import '../models/listing_item.dart';
import '../models/release_flags.dart';
import '../models/release_info.dart';
import 'store_repository.dart';

/// In-memory repository with realistic demo data.
///
/// Used automatically when the backend is unreachable so the UI stays fully
/// browsable offline. Screenshots and logos use `picsum.photos` placeholders
/// with stable seeds.
class MockStoreRepository implements StoreRepository {
  MockStoreRepository({List<ListingItem>? items})
      : _items = items ?? buildItems();

  final List<ListingItem> _items;

  /// The full demo catalogue: 10 items covering every core category plus a
  /// `custom:` type.
  static List<ListingItem> buildItems() => const <ListingItem>[
        ListingItem(
          id: 'fluxpad',
          name: 'FluxPad',
          category: 'app',
          github: 'https://github.com/flux-labs/fluxpad',
          logo: 'https://picsum.photos/seed/logo-fluxpad/240/240',
          description:
              'A blazing-fast markdown notebook with offline sync and '
              'infinite canvas.',
          author: 'flux-labs',
          latestVersion: '2.4.1',
          publishedAt: '2026-11-28T09:14:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/fluxpad-1/900/520',
            'https://picsum.photos/seed/fluxpad-2/900/520',
            'https://picsum.photos/seed/fluxpad-3/900/520',
          ],
          tags: <String>['notes', 'markdown', 'offline'],
          stars: 18432,
          downloadCount: 264110,
          release: ReleaseFlags(
            android: true,
            ios: true,
            windows: true,
            macos: true,
            linux: true,
            linuxFormats: <String>['appimage', 'deb'],
          ),
        ),
        ListingItem(
          id: 'kanban-desktop',
          name: 'Kanban Desktop',
          category: 'app',
          github: 'https://github.com/boardworks/kanban-desktop',
          logo: 'https://picsum.photos/seed/logo-kanban/240/240',
          description:
              'Local-first kanban boards with keyboard-driven workflows and '
              'Git-backed storage.',
          author: 'boardworks',
          latestVersion: '1.9.0',
          publishedAt: '2026-12-02T16:42:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/kanban-1/900/520',
            'https://picsum.photos/seed/kanban-2/900/520',
          ],
          tags: <String>['productivity', 'boards'],
          stars: 9210,
          downloadCount: 88340,
          release: ReleaseFlags(
            windows: true,
            macos: true,
            linux: true,
            linuxFormats: <String>['appimage', 'flatpak'],
          ),
        ),
        ListingItem(
          id: 'code-review-skill',
          name: 'Code Review Skill',
          category: 'ai-skill',
          github: 'https://github.com/agentcraft/code-review-skill',
          logo: 'https://picsum.photos/seed/logo-crskill/240/240',
          description:
              'An AI agent skill that reviews pull requests against your '
              'team\'s conventions.',
          author: 'agentcraft',
          latestVersion: '3.1.2',
          publishedAt: '2026-12-05T11:05:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/crskill-1/900/520',
            'https://picsum.photos/seed/crskill-2/900/520',
          ],
          tags: <String>['ai-skill', 'review', 'agents'],
          stars: 24187,
          downloadCount: 51207,
          release: ReleaseFlags.none(),
        ),
        ListingItem(
          id: 'commit-genius',
          name: 'Commit Genius',
          category: 'ai-skill',
          github: 'https://github.com/agentcraft/commit-genius',
          logo: 'https://picsum.photos/seed/logo-commitgenius/240/240',
          description:
              'Writes conventional commit messages from your staged diff, '
              'with scope detection.',
          author: 'agentcraft',
          latestVersion: '1.4.0',
          publishedAt: '2026-11-19T08:20:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/commitgenius-1/900/520',
          ],
          tags: <String>['ai-skill', 'git', 'conventional-commits'],
          stars: 6740,
          downloadCount: 30118,
          release: ReleaseFlags.none(),
        ),
        ListingItem(
          id: 'gh-standup',
          name: 'gh standup',
          category: 'cli-tool',
          github: 'https://github.com/octotools/gh-standup',
          logo: 'https://picsum.photos/seed/logo-standup/240/240',
          description:
              'Your daily GitHub digest in one command: PRs, reviews, and '
              'mentions.',
          author: 'octotools',
          latestVersion: '0.8.3',
          publishedAt: '2026-12-06T07:55:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/standup-1/900/520',
            'https://picsum.photos/seed/standup-2/900/520',
          ],
          tags: <String>['cli', 'github', 'terminal'],
          stars: 12980,
          downloadCount: 145900,
          release: ReleaseFlags(
            windows: true,
            macos: true,
            linux: true,
            linuxFormats: <String>['deb', 'rpm', 'tar.gz'],
          ),
        ),
        ListingItem(
          id: 'env-vault',
          name: 'env-vault',
          category: 'cli-tool',
          github: 'https://github.com/octotools/env-vault',
          logo: 'https://picsum.photos/seed/logo-envvault/240/240',
          description:
              'Encrypted .env manager with team sharing and per-environment '
              'secrets.',
          author: 'octotools',
          latestVersion: '4.0.0',
          publishedAt: '2026-10-30T13:31:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/envvault-1/900/520',
          ],
          tags: <String>['cli', 'secrets', 'security'],
          stars: 5321,
          downloadCount: 40122,
          release: ReleaseFlags(
            windows: true,
            macos: true,
            linux: true,
            linuxFormats: <String>['snap', 'tar.gz'],
          ),
        ),
        ListingItem(
          id: 'json-sculptor',
          name: 'JSON Sculptor',
          category: 'tools',
          github: 'https://github.com/devtools-collective/json-sculptor',
          logo: 'https://picsum.photos/seed/logo-jsonsculptor/240/240',
          description:
              'Interactive JSON editor with schema validation, diffing and '
              'path queries.',
          author: 'devtools-collective',
          latestVersion: '2.0.5',
          publishedAt: '2026-11-11T10:00:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/jsonsculptor-1/900/520',
            'https://picsum.photos/seed/jsonsculptor-2/900/520',
          ],
          tags: <String>['json', 'editor', 'schema'],
          stars: 7865,
          downloadCount: 66204,
          release: ReleaseFlags(
            windows: true,
            macos: true,
            linux: true,
            linuxFormats: <String>['appimage'],
          ),
        ),
        ListingItem(
          id: 'quillscript',
          name: 'QuillScript',
          category: 'language',
          github: 'https://github.com/quill-lang/quillscript',
          logo: 'https://picsum.photos/seed/logo-quillscript/240/240',
          description:
              'A tiny scripting language for embedding config and templates, '
              'with first-class UTF-8.',
          author: 'quill-lang',
          latestVersion: '0.12.1',
          publishedAt: '2026-12-01T18:47:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/quillscript-1/900/520',
            'https://picsum.photos/seed/quillscript-2/900/520',
          ],
          tags: <String>['language', 'interpreter', 'dsl'],
          stars: 15602,
          downloadCount: 22760,
          release: ReleaseFlags(
            windows: true,
            macos: true,
            linux: true,
            linuxFormats: <String>['deb', 'tar.gz'],
          ),
        ),
        ListingItem(
          id: 'theme-forge',
          name: 'Theme Forge',
          category: 'custom:theme',
          github: 'https://github.com/nightshift/theme-forge',
          logo: 'https://picsum.photos/seed/logo-themeforge/240/240',
          description:
              'Generate consistent editor themes from a single color seed.',
          author: 'nightshift',
          latestVersion: '1.2.7',
          publishedAt: '2026-09-24T12:12:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/themeforge-1/900/520',
          ],
          tags: <String>['themes', 'design', 'custom'],
          stars: 3412,
          downloadCount: 18455,
          release: ReleaseFlags.none(),
        ),
        ListingItem(
          id: 'pdf-piper',
          name: 'PDF Piper',
          category: 'tools',
          github: 'https://github.com/devtools-collective/pdf-piper',
          logo: 'https://picsum.photos/seed/logo-pdfpiper/240/240',
          description:
              'Pipe PDFs through your terminal: extract, merge, split and '
              'redact.',
          author: 'devtools-collective',
          latestVersion: '3.3.0',
          publishedAt: '2026-11-05T15:26:00Z',
          screenshots: <String>[
            'https://picsum.photos/seed/pdfpiper-1/900/520',
          ],
          tags: <String>['pdf', 'cli', 'documents'],
          stars: 4188,
          downloadCount: 27690,
          release: ReleaseFlags(
            windows: true,
            macos: true,
            linux: true,
            linuxFormats: <String>['deb', 'rpm'],
          ),
        ),
      ];

  @override
  bool get isOffline => true;

  List<ListingItem> get all => List.unmodifiable(_items);

  @override
  Future<List<ListingItem>> fetchIndex() async => all;

  @override
  Future<List<ListingItem>> fetchTrending() async {
    final List<ListingItem> sorted = List<ListingItem>.of(_items)
      ..sort((ListingItem a, ListingItem b) => b.stars.compareTo(a.stars));
    return sorted.take(6).toList(growable: false);
  }

  @override
  Future<List<ListingItem>> fetchNew() async {
    final List<ListingItem> sorted = List<ListingItem>.of(_items)
      ..sort((ListingItem a, ListingItem b) => _date(b).compareTo(_date(a)));
    return sorted.take(6).toList(growable: false);
  }

  @override
  Future<List<ListingItem>> fetchCategory(String category) async => _items
      .where((ListingItem item) => item.category == category)
      .toList(growable: false);

  @override
  Future<ItemDetail> fetchItem(String id) async {
    final int index = _items.indexWhere((ListingItem i) => i.id == id);
    if (index == -1) throw StateError('Unknown item: $id');
    return buildDetail(_items[index]);
  }

  @override
  Future<void> trackDownload({
    required String itemId,
    required String platform,
    String? version,
  }) async {}

  static DateTime _date(ListingItem item) =>
      DateTime.tryParse(item.publishedAt ?? '') ?? DateTime(1970);

  /// Builds a rich detail payload (readme + per-platform releases) for an
  /// item of the demo catalogue.
  static ItemDetail buildDetail(ListingItem item) {
    final List<ReleaseInfo> releases = <ReleaseInfo>[
      for (final String platform in item.release.availablePlatforms)
        ReleaseInfo(
          platform: platform,
          version: item.latestVersion ?? '1.0.0',
          name: _assetName(item, platform),
          url: '${item.github}/releases/latest',
          publishedAt: item.publishedAt,
          size: '${(item.downloadCount % 40) + 4}.2 MB',
          format: platform == 'linux' && item.release.linuxFormats.isNotEmpty
              ? item.release.linuxFormats.first
              : null,
          changelog: '- Improves startup time by 18%\n'
              '- Fixes rare crash when the repo has no releases\n'
              '- Adds dark-mode friendly defaults',
        ),
    ];
    return ItemDetail(
      id: item.id,
      name: item.name,
      category: item.category,
      github: item.github,
      logo: item.logo,
      description: item.description,
      readme: _readme(item),
      author: item.author,
      latestVersion: item.latestVersion,
      publishedAt: item.publishedAt,
      screenshots: item.screenshots,
      tags: item.tags,
      stars: item.stars,
      downloadCount: item.downloadCount,
      release: item.release,
      releases: releases,
      changelog: '## What\'s new in ${item.latestVersion ?? '1.0.0'}\n\n'
          '- Improves startup time by 18%\n'
          '- Fixes rare crash when the repo has no releases\n'
          '- Adds dark-mode friendly defaults',
    );
  }

  static String _assetName(ListingItem item, String platform) {
    final String version = item.latestVersion ?? '1.0.0';
    return switch (platform) {
      'windows' => '${item.name.replaceAll(' ', '-')}-Setup-$version.exe',
      'macos' => '${item.name.replaceAll(' ', '-')}-$version.dmg',
      'android' => '${item.name.replaceAll(' ', '-')}-$version.apk',
      'linux' => '${item.name.replaceAll(' ', '-')}-$version'
          '${item.release.linuxFormats.isNotEmpty ? '.${item.release.linuxFormats.first}' : '.tar.gz'}',
      _ => '${item.name.replaceAll(' ', '-')}-$version',
    };
  }

  static String _readme(ListingItem item) => '''
# ${item.name}

${item.description ?? ''}

[![Stars](https://img.shields.io/badge/stars-${item.stars}-yellow)](${item.github})
[![Downloads](https://img.shields.io/badge/downloads-${item.downloadCount}-blue)](${item.github})

## About

**${item.name}** is maintained by [${item.author ?? 'the community'}](${item.github})
and distributed through OpenStore. Install it with one click, or grab a
release directly from the repository.

## Features

- Fast, dependency-light and fully offline capable
- Keyboard-first UX with sensible defaults
- Configurable via a single `${item.id}.store.md` manifest
- Automated releases for every supported platform

## Install

| Platform | How |
| --- | --- |
${item.release.availablePlatforms.map((String p) => '| ${p[0].toUpperCase()}${p.substring(1)} | One-click install in OpenStore |').join('\n')}
${item.isSyncable ? '| Any | OpenStore syncs the files into a folder you choose |\n' : ''}
## Quick start

```bash
git clone ${item.github}
cd ${item.id}
./install.sh
```

## License

MIT © ${item.author ?? item.id}
''';
}
