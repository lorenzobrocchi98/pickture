import 'package:material_ui/material_ui.dart';

/// Visible progress indicator with a text label (procedure §15).
class ReviewProgressBar extends StatelessWidget {
  const ReviewProgressBar({
    super.key,
    required this.done,
    required this.total,
    required this.label,
    this.height = 8,
  });

  final int done;
  final int total;

  /// Text such as "120 of 200 reviewed". It is also the semantic label.
  final String label;
  final double height;

  double get fraction => total <= 0 ? 0 : (done / total).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: label,
      value: '${(fraction * 100).round()}%',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(height),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: height,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 6),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
