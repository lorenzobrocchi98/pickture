import 'package:material_ui/material_ui.dart';

import '../models/cleanup_model.dart';
import '../models/photo_model.dart';
import '../services/app_controller.dart';
import '../utils/date_utils.dart';
import '../utils/strings.dart';
import '../widgets/photo_card.dart';

/// Review screen (procedure §8.3 and §11, steps 1–6).
///
/// Shows every photo marked DELETE. Nothing is deleted until the user
/// confirms the warning dialog.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;
    final photos = app.markedForDeletion;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('reviewTitle')),
        actions: [
          if (photos.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'clear') _confirmClear(context, app, s);
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'clear', child: Text(s.t('clearList'))),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: photos.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    s.t('reviewEmpty'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      s.t('selectedCount', {'n': photos.length}),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      s.t('reviewHint'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 140,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      itemCount: photos.length,
                      itemBuilder: (context, i) =>
                          _GridTile(photo: photos[i], app: app, s: s),
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.t('backToReview')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: Text(s.t('deleteN', {'n': photos.length})),
                  onPressed: photos.isEmpty
                      ? null
                      : () => _confirmAndDelete(context, app, s, photos),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    AppController app,
    Strings s,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('clearListTitle')),
        content: Text(s.t('clearListBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('clearList')),
          ),
        ],
      ),
    );
    if (ok == true) await app.clearDeletionList();
  }

  /// Steps 3–6 (count, warn, confirm, allow cancel), then steps 7–13.
  Future<void> _confirmAndDelete(
    BuildContext context,
    AppController app,
    Strings s,
    List<PhotoModel> photos,
  ) async {
    // Keep a fixed copy: only these photos are sent (procedure §11.1).
    final confirmed = List<PhotoModel>.unmodifiable(photos);
    final theme = Theme.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error),
        title: Text(s.t('confirmTitle', {'n': confirmed.length})),
        content: SingleChildScrollView(child: Text(s.t('confirmBody'))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.t('confirmDelete', {'n': confirmed.length})),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    // Progress dialog while the operating system handles the request.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(child: Text(s.t('deleting'))),
            ],
          ),
        ),
      ),
    );

    DeletionOutcome? outcome;
    Object? error;
    try {
      outcome = await app.deleteConfirmed(confirmed);
    } catch (e) {
      error = e;
    }
    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // Progress dialog.

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.t('resultTitle')),
        content: SingleChildScrollView(
          child: Text(_resultText(s, outcome, error)),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.t('ok')),
          ),
        ],
      ),
    );
  }

  /// Reports exactly what the operating system confirmed (§11.1).
  static String _resultText(Strings s, DeletionOutcome? o, Object? error) {
    if (o == null) {
      return s.t('resultError', {'error': error ?? ''});
    }
    final lines = <String>[
      s.t('resultDeleted', {'n': o.deleted.length}),
    ];
    if (o.notDeleted.isNotEmpty) {
      lines.add(s.t('resultNotDeleted', {'n': o.notDeleted.length}));
    }
    if (o.missing.isNotEmpty) {
      lines.add(s.t('resultMissing', {'n': o.missing.length}));
    }
    if (o.errorMessage != null) {
      lines.add(s.t('resultError', {'error': o.errorMessage!}));
    }
    return lines.join('\n\n');
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({required this.photo, required this.app, required this.s});

  final PhotoModel photo;
  final AppController app;
  final Strings s;

  @override
  Widget build(BuildContext context) {
    final date = photo.createdAt;
    final label = date == null
        ? s.t('photoNoDate')
        : s.t('photoFrom', {
            'date': PhotoDates.photoDate(date, app.languageCode),
          });
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PhotoThumbnail(photo: photo, size: 300, semanticLabel: label),
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PhotoViewerScreen(photo: photo),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: IconButton.filledTonal(
              tooltip: s.t('removeFromList'),
              iconSize: 20,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.undo),
              onPressed: () => app.removeFromDeletion(photo),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full view of one selected photo (procedure §8.3, "Open a photo").
class PhotoViewerScreen extends StatelessWidget {
  const PhotoViewerScreen({super.key, required this.photo});

  final PhotoModel photo;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;
    final date = photo.createdAt;
    final marked = app.decisionOf(photo.id) == PhotoDecision.delete;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          date == null
              ? s.t('unknownDate')
              : PhotoDates.photoDate(date, app.languageCode),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: PhotoThumbnail(
                    photo: photo,
                    size: 2000,
                    fit: BoxFit.contain,
                    semanticLabel: s.t('photo'),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.t(marked ? 'statusMarkedDelete' : 'statusKeep'),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  if (marked)
                    FilledButton.icon(
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(s.t('keepThisPhoto')),
                      onPressed: () async {
                        await app.removeFromDeletion(photo);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
