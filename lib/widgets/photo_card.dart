import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/photo_model.dart';
import '../services/app_controller.dart';
import '../utils/date_utils.dart';

/// Shows a thumbnail of one photo. Image data is read on demand, so the app
/// never holds every full-resolution image in memory (procedure §9.5).
class PhotoThumbnail extends StatefulWidget {
  const PhotoThumbnail({
    super.key,
    required this.photo,
    this.size = 300,
    this.fit = BoxFit.cover,
    this.semanticLabel,
  });

  final PhotoModel photo;

  /// Requested thumbnail edge length in pixels.
  final int size;
  final BoxFit fit;
  final String? semanticLabel;

  @override
  State<PhotoThumbnail> createState() => _PhotoThumbnailState();
}

class _PhotoThumbnailState extends State<PhotoThumbnail> {
  Future<Uint8List?>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  @override
  void didUpdateWidget(PhotoThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo.id != widget.photo.id ||
        oldWidget.size != widget.size) {
      _future = _load();
    }
  }

  Future<Uint8List?> _load() => AppScope.read(context)
      .photoService
      .thumbnail(widget.photo.id, size: widget.size);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: widget.fit,
            gaplessPlayback: true,
            semanticLabel: widget.semanticLabel,
          );
        }
        final done = snapshot.connectionState == ConnectionState.done;
        return ColoredBox(
          color: scheme.surfaceContainerHighest,
          child: Center(
            child: done
                ? Icon(
                    Icons.broken_image_outlined,
                    color: scheme.onSurfaceVariant,
                    semanticLabel: widget.semanticLabel,
                  )
                : const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
          ),
        );
      },
    );
  }
}

/// The card on the swipe screen (procedure §8.2).
///
/// [horizontalOffset] is the drag position from -100 (left) to 100 (right).
/// A label with text and an icon shows the decision that the swipe will set,
/// so colour is not the only signal (procedure §15).
class PhotoCard extends StatelessWidget {
  const PhotoCard({
    super.key,
    required this.photo,
    required this.horizontalOffset,
    required this.keepLabel,
    required this.deleteLabel,
    required this.unknownDateLabel,
    required this.semanticLabel,
  });

  final PhotoModel photo;
  final int horizontalOffset;
  final String keepLabel;
  final String deleteLabel;
  final String unknownDateLabel;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = AppScope.of(context).languageCode;
    final date = photo.createdAt;
    final dateText =
        date == null ? unknownDateLabel : PhotoDates.photoDate(date, locale);
    final strength = (horizontalOffset.abs() / 100).clamp(0.0, 1.0);

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: Colors.black,
            child: PhotoThumbnail(
              photo: photo,
              size: 1200,
              fit: BoxFit.contain,
              semanticLabel: semanticLabel,
            ),
          ),
          // Date strip.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black54],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 14),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        dateText,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(color: Colors.white),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (horizontalOffset != 0)
            Positioned(
              top: 24,
              left: horizontalOffset > 0 ? 20 : null,
              right: horizontalOffset < 0 ? 20 : null,
              child: Opacity(
                opacity: strength,
                child: _DecisionStamp(
                  label: horizontalOffset > 0 ? keepLabel : deleteLabel,
                  icon: horizontalOffset > 0
                      ? Icons.check_circle_outline
                      : Icons.delete_outline,
                  color: horizontalOffset > 0
                      ? Colors.green.shade600
                      : theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DecisionStamp extends StatelessWidget {
  const _DecisionStamp({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black54,
        border: Border.all(color: color, width: 3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
