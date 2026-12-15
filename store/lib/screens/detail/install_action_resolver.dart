import 'package:material_ui/material_ui.dart';

import '../../models/item_detail.dart';
import '../../models/store_category.dart';
import '../../state/installed_items_controller.dart';
import '../../widgets/install_button.dart';

/// Resolves the primary action button on an item detail page.
///
/// - already installed → "Installed" / "Update" ("Sync update" for sync items)
/// - iOS → "View on GitHub" (never claims an IPA install)
/// - sync-type items (`ai-skill`) → "Sync" into a chosen folder
/// - no release for this platform → "Download source" (GitHub source ZIP,
///   exactly what cloning the repo would give you)
/// - otherwise → "Install"
InstallAction resolveInstallAction({
  required ItemDetail detail,
  required String platform,
  InstalledEntry? entry,
}) {
  if (entry != null) {
    if (entry.hasUpdate) {
      final bool syncable = StoreCategories.isSyncable(detail.category);
      return InstallAction(
        label: syncable ? 'Sync update' : 'Update',
        icon: Icons.system_update_alt_rounded,
        target: syncable ? InstallTarget.sync : InstallTarget.download,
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
    return const InstallAction(
      label: 'Sync',
      icon: Icons.sync_rounded,
      target: InstallTarget.sync,
    );
  }
  if (!detail.release.supports(platform)) {
    return const InstallAction(
      label: 'Download source',
      icon: Icons.file_download_rounded,
      target: InstallTarget.downloadSource,
    );
  }
  return const InstallAction(
    label: 'Install',
    icon: Icons.download_rounded,
    target: InstallTarget.download,
  );
}
