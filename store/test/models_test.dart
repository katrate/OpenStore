import 'package:flutter_test/flutter_test.dart';

import 'package:openstore/models/listing_item.dart';
import 'package:openstore/models/manifest.dart';
import 'package:openstore/models/release_flags.dart';

void main() {
  group('ListingItem', () {
    test('parses a valid payload', () {
      final ListingItem item = ListingItem.fromJson(<String, dynamic>{
        'id': 'my-tool',
        'name': 'My Tool',
        'category': 'cli-tool',
        'github': 'https://github.com/acme/my-tool',
        'logo': 'submissions/assets/my-tool.png',
        'screenshots': <String>['https://picsum.photos/seed/a/900/520'],
        'description': 'A tool',
        'stars': 1234,
        'downloadCount': 5678,
        'author': 'acme',
        'latestVersion': '1.2.3',
        'publishedAt': '2026-12-01T00:00:00Z',
        'tags': <String>['cli'],
        'release': <String, dynamic>{
          'android': 'n',
          'ios': 'n',
          'windows': 'y',
          'mac': 'n',
          'linux': 'y',
          'linux_formats': <String>['deb', 'tar.gz'],
        },
      });

      expect(item.id, 'my-tool');
      expect(item.name, 'My Tool');
      expect(item.category, 'cli-tool');
      expect(item.stars, 1234);
      expect(item.downloadCount, 5678);
      expect(item.release.windows, isTrue);
      expect(item.release.linux, isTrue);
      expect(item.release.android, isFalse);
      expect(item.release.linuxFormats, <String>['deb', 'tar.gz']);
      expect(item.release.supports('windows'), isTrue);
      expect(item.hasAnyRelease, isTrue);
      expect(item.isSyncable, isFalse);
    });

    test('throws when a required field is missing', () {
      expect(
        () => ListingItem.fromJson(<String, dynamic>{'name': 'No id'}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => ListingItem.fromJson(<String, dynamic>{'id': 'no-name'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('round-trips through toJson', () {
      final ListingItem original = ListingItem.fromJson(<String, dynamic>{
        'id': 'round',
        'name': 'Round',
        'category': 'app',
        'stars': 10,
      });
      final ListingItem parsed = ListingItem.fromJson(original.toJson());
      expect(parsed, original);
      expect(parsed.stars, 10);
    });
  });

  group('ReleaseFlags', () {
    test('accepts manifest y/n strings and API booleans', () {
      const ReleaseFlags manifestStyle = ReleaseFlags(
        android: true,
        ios: false,
        windows: true,
        macos: false,
        linux: true,
        linuxFormats: <String>['appimage'],
      );
      expect(manifestStyle.availablePlatforms, <String>[
        'android',
        'windows',
        'linux',
      ]);

      final ReleaseFlags apiStyle = ReleaseFlags.fromJson(<String, dynamic>{
        'android': false,
        'ios': true,
        'windows': true,
        'mac': false,
        'linux': false,
      });
      expect(apiStyle.ios, isTrue);
      expect(apiStyle.supports('ios'), isTrue);
      expect(apiStyle.supports('linux'), isFalse);
      expect(apiStyle.hasAnyRelease, isTrue);
    });
  });

  group('Manifest', () {
    const String source = '''---
name: My Tool
github: https://github.com/acme/my-tool
category: cli-tool
logo: submissions/assets/my-tool.png
screenshots:
  - https://picsum.photos/seed/shot/900/520
tags:
  - cli
  - terminal
author: acme
release:
  android: n
  windows: y
  mac: n
  linux: y
  linux_formats:
    - deb
---

# My Tool

Body markdown.
''';

    test('parses frontmatter, lists and the markdown body', () {
      final Manifest manifest = Manifest.parse(source);
      expect(manifest.name, 'My Tool');
      expect(manifest.github, 'https://github.com/acme/my-tool');
      expect(manifest.category, 'cli-tool');
      expect(manifest.screenshots, hasLength(1));
      expect(manifest.tags, <String>['cli', 'terminal']);
      expect(manifest.author, 'acme');
      expect(manifest.release.windows, isTrue);
      expect(manifest.release.linuxFormats, <String>['deb']);
      expect(manifest.body, contains('# My Tool'));
      expect(Manifest.idFromFileName('my-tool.store.md'), 'my-tool');
    });

    test('throws when a required field is missing', () {
      expect(
        () => Manifest.parse('---\nname: Only name\n---\nbody'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => Manifest.parse('---\n'
            'name: Bad\n'
            'github: https://github.com/acme/bad\n'
            'category: nope\n'
            '---\n'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
