import 'package:material_ui/material_ui.dart';

/// DELETE, UNDO and KEEP controls (procedure §8.2).
///
/// Each control has an icon and a text label, so the decision does not
/// depend on colour only (procedure §15).
class SwipeButtons extends StatelessWidget {
  const SwipeButtons({
    super.key,
    required this.onDelete,
    required this.onUndo,
    required this.onKeep,
    required this.deleteLabel,
    required this.undoLabel,
    required this.keepLabel,
  });

  /// Null disables the control.
  final VoidCallback? onDelete;
  final VoidCallback? onUndo;
  final VoidCallback? onKeep;
  final String deleteLabel;
  final String undoLabel;
  final String keepLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            label: deleteLabel,
            icon: Icons.delete_outline,
            onPressed: onDelete,
            background: scheme.errorContainer,
            foreground: scheme.onErrorContainer,
          ),
        ),
        const SizedBox(width: 12),
        _ActionButton(
          label: undoLabel,
          icon: Icons.undo,
          onPressed: onUndo,
          background: scheme.surfaceContainerHighest,
          foreground: scheme.onSurface,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _ActionButton(
            label: keepLabel,
            icon: Icons.check_circle_outline,
            onPressed: onKeep,
            background: scheme.primaryContainer,
            foreground: scheme.onPrimaryContainer,
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.background,
    required this.foreground,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      enabled: onPressed != null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          minimumSize: const Size(64, 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
