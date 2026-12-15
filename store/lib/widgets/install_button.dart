import 'package:material_ui/material_ui.dart';

/// Lifecycle of the primary action button on an item detail page.
enum InstallPhase {
  /// Nothing installed yet.
  idle,

  /// Download / sync in flight.
  downloading,

  /// Installed at the latest version.
  installed,

  /// Installed, but the catalogue knows a newer version.
  updateAvailable,
}

/// Resolves how an item should be installed on the current platform.
///
/// - sync-type items (`ai-skill`) → "Sync" into a chosen folder
/// - iOS → "View on GitHub" (never claims an IPA install)
/// - items without a release for this platform → "Download source" (GitHub ZIP)
/// - otherwise → "Install" / "Update" / "Installed"
class InstallAction {
  const InstallAction({
    required this.label,
    required this.icon,
    required this.target,
    this.phase = InstallPhase.idle,
  });

  final String label;
  final IconData icon;
  final InstallTarget target;
  final InstallPhase phase;
}

/// What pressing the button should do.
enum InstallTarget {
  download,
  sync,
  openGithub,

  /// Download the repository's source-code ZIP (no runnable release here).
  downloadSource,
  none,
}

class InstallButton extends StatelessWidget {
  const InstallButton({
    super.key,
    required this.action,
    this.onPressed,
    this.progress,
    this.expanded = true,
  });

  final InstallAction action;
  final VoidCallback? onPressed;
  final double? progress;
  final bool expanded;

  bool get _busy => action.phase == InstallPhase.downloading;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    final Color background;
    final Color foreground;
    switch (action.phase) {
      case InstallPhase.installed:
        background = scheme.secondaryContainer;
        foreground = scheme.onSecondaryContainer;
      case InstallPhase.updateAvailable:
        background = scheme.primary;
        foreground = scheme.onPrimary;
      case InstallPhase.idle:
      case InstallPhase.downloading:
        background = scheme.primary;
        foreground = scheme.onPrimary;
    }

    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (_busy) ...<Widget>[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              value: progress,
              color: foreground,
            ),
          ),
          const SizedBox(width: 10),
        ] else ...<Widget>[
          Icon(action.icon, size: 19, color: foreground),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            _busy && progress != null
                ? '${(progress! * 100).round()}%'
                : action.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );

    final Widget button = Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _busy ? null : onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          alignment: Alignment.center,
          child: content,
        ),
      ),
    );

    if (!expanded) return button;
    return SizedBox(width: double.infinity, child: button);
  }
}
