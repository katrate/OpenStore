import 'package:flutter_test/flutter_test.dart';

import 'package:openstore/models/item_detail.dart';
import 'package:openstore/models/release_flags.dart';
import 'package:openstore/screens/detail/install_action_resolver.dart';
import 'package:openstore/state/installed_items_controller.dart';
import 'package:openstore/widgets/install_button.dart';

ItemDetail buildDetail({String category = 'app', ReleaseFlags? release}) =>
    ItemDetail(
      id: 'my-app',
      name: 'My App',
      category: category,
      github: 'https://github.com/owner/repo',
      release: release ?? const ReleaseFlags.none(),
    );

void main() {
  group('resolveInstallAction', () {
    test('no release for this platform → Download source (source ZIP)', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(), // ReleaseFlags.none() supports nothing
        platform: 'windows',
      );
      expect(action.label, 'Download source');
      expect(action.target, InstallTarget.downloadSource);
      expect(action.phase, InstallPhase.idle);
    });

    test('listing-only item (all platforms n) → Download source', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(
          release: const ReleaseFlags(
            android: false,
            windows: false,
            macos: false,
            ios: false,
            linux: false,
          ),
        ),
        platform: 'linux',
      );
      expect(action.target, InstallTarget.downloadSource);
    });

    test('release available on this platform → Install', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(release: const ReleaseFlags(windows: true)),
        platform: 'windows',
      );
      expect(action.label, 'Install');
      expect(action.target, InstallTarget.download);
    });

    test('iOS always shows View on GitHub, never Install', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(release: const ReleaseFlags(ios: true)),
        platform: 'ios',
      );
      expect(action.label, 'View on GitHub');
      expect(action.target, InstallTarget.openGithub);
    });

    test('syncable category → Sync regardless of release flags', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(category: 'ai-skill'),
        platform: 'windows',
      );
      expect(action.label, 'Sync');
      expect(action.target, InstallTarget.sync);
    });

    test('installed at latest → Installed with no target', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(release: const ReleaseFlags(windows: true)),
        platform: 'windows',
        entry: const InstalledEntry(
          id: 'my-app',
          name: 'My App',
          category: 'app',
          installedVersion: '1.0.0',
          latestVersion: '1.0.0',
        ),
      );
      expect(action.label, 'Installed');
      expect(action.target, InstallTarget.none);
      expect(action.phase, InstallPhase.installed);
    });

    test('installed with newer catalogue version → Update', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(release: const ReleaseFlags(windows: true)),
        platform: 'windows',
        entry: const InstalledEntry(
          id: 'my-app',
          name: 'My App',
          category: 'app',
          installedVersion: '1.0.0',
          latestVersion: '2.0.0',
        ),
      );
      expect(action.label, 'Update');
      expect(action.target, InstallTarget.download);
      expect(action.phase, InstallPhase.updateAvailable);
    });

    test('syncable installed with newer version → Sync update', () {
      final InstallAction action = resolveInstallAction(
        detail: buildDetail(category: 'ai-skill'),
        platform: 'windows',
        entry: const InstalledEntry(
          id: 'my-skill',
          name: 'My Skill',
          category: 'ai-skill',
          installedVersion: '1.0.0',
          latestVersion: '2.0.0',
          syncFolder: '/skills',
        ),
      );
      expect(action.label, 'Sync update');
      expect(action.target, InstallTarget.sync);
      expect(action.phase, InstallPhase.updateAvailable);
    });
  });
}
