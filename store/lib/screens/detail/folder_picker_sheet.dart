import 'package:material_ui/material_ui.dart';

/// File-picker-style bottom sheet that resolves a local sync folder.
///
/// The real file picker is stubbed: suggested folders and a free-form path
/// are offered instead of opening a native dialog, so the flow works on every
/// platform without extra plugins.
class FolderPickerSheet extends StatelessWidget {
  const FolderPickerSheet({super.key, this.itemName});

  final String? itemName;

  static const List<String> suggestions = <String>[
    '~/.openstore/skills',
    '~/.claude/skills',
    '~/Projects/ai-skills',
    '~/.config/openstore',
  ];

  /// Opens the sheet and returns the chosen path, or `null` when cancelled.
  static Future<String?> show(BuildContext context, {String? itemName}) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FolderPickerSheet(itemName: itemName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Choose a folder', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            itemName == null
                ? 'The files will be synced into the folder you pick.'
                : '"$itemName" will be synced into the folder you pick.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          for (final String folder in suggestions)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.folder_rounded,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                folder,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).pop(folder),
            ),
          const SizedBox(height: 8),
          const _CustomPathField(),
        ],
      ),
    );
  }
}

class _CustomPathField extends StatefulWidget {
  const _CustomPathField();

  @override
  State<_CustomPathField> createState() => _CustomPathFieldState();
}

class _CustomPathFieldState extends State<_CustomPathField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Expanded(
          child: TextField(
            controller: _controller,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: 'monospace',
            ),
            decoration: const InputDecoration(
              hintText: '/custom/path/to/folder',
            ),
            onSubmitted: (String value) {
              if (value.trim().isNotEmpty) {
                Navigator.of(context).pop(value.trim());
              }
            },
          ),
        ),
        const SizedBox(width: 10),
        FilledButton(
          onPressed: () {
            final String value = _controller.text.trim();
            if (value.isNotEmpty) Navigator.of(context).pop(value);
          },
          child: const Text('Choose'),
        ),
      ],
    );
  }
}
