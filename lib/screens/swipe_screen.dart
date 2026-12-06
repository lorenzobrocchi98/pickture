import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';

import '../models/cleanup_model.dart';
import '../models/photo_model.dart';
import '../services/app_controller.dart';
import '../utils/date_utils.dart';
import '../utils/strings.dart';
import '../widgets/photo_card.dart';
import '../widgets/progress_bar.dart';
import '../widgets/swipe_buttons.dart';
import 'review_screen.dart';

/// Swipe screen (procedure §8.2 and §10).
///
/// A swipe changes only the review decision. It never deletes a photo.
class SwipeScreen extends StatefulWidget {
  const SwipeScreen({super.key, required this.scope});

  /// Month key, [MonthKey.unknown] or [MonthKey.all].
  final String scope;

  @override
  State<SwipeScreen> createState() => _SwipeScreenState();
}

class _SwipeScreenState extends State<SwipeScreen> {
  final CardSwiperController _swiper = CardSwiperController();

  ReviewSession? _session;

  /// Photos still to review when the session opened, plus photos that UNDO
  /// brings back. Items before [_index] have a decision.
  List<PhotoModel> _queue = [];
  int _index = 0;
  bool _canUndo = false;
  bool _busy = false;

  /// A new key rebuilds the card stack at [_index] (after UNDO).
  Key _swiperKey = UniqueKey();

  bool get _finished => _index >= _queue.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _swiper.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final app = AppScope.read(context);
    final session = await app.openSession(widget.scope);
    final queue = app
        .photosFor(widget.scope)
        .where((p) => app.decisionOf(p.id) == PhotoDecision.undecided)
        .toList();
    final canUndo = await app.canUndo(session.id);
    if (!mounted) return;
    setState(() {
      _session = session;
      _queue = queue;
      _index = 0;
      _canUndo = canUndo;
      _swiperKey = UniqueKey();
    });
    if (queue.isEmpty && app.photosFor(widget.scope).isNotEmpty) {
      await app.completeSession(session.id);
    }
  }

  // Swipe left: DELETE. Swipe right: KEEP (procedure §8.2 table).
  bool _onSwipe(
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
  ) {
    final PhotoDecision decision;
    if (direction == CardSwiperDirection.left) {
      decision = PhotoDecision.delete;
    } else if (direction == CardSwiperDirection.right) {
      decision = PhotoDecision.keep;
    } else {
      return false;
    }
    final session = _session;
    if (session == null || previousIndex >= _queue.length) return false;

    final app = AppScope.read(context);
    final photo = _queue[previousIndex];

    // 1. Set the decision. 2. Save it. 3. Update progress. 4. Next photo.
    app.decide(photo, decision, sessionId: session.id).then((saved) {
      if (!saved && mounted) _showSnack(app.strings.t('saveFailed'));
    });
    setState(() {
      _index = currentIndex ?? _queue.length;
      _canUndo = true;
    });
    if (currentIndex == null) app.completeSession(session.id);
    return true;
  }

  Future<void> _undo() async {
    final session = _session;
    if (session == null || _busy) return;
    _busy = true;
    final app = AppScope.read(context);
    final s = app.strings;
    try {
      final wasFinished = _finished;
      final assetId = await app.undoLast(session.id);
      final canUndo = await app.canUndo(session.id);
      if (!mounted) return;
      if (assetId == null) {
        setState(() => _canUndo = false);
        _showSnack(s.t('nothingToUndo'));
        return;
      }
      if (wasFinished) await app.reopenSession(session.id);

      // Restore the photo as the current card (procedure §10, UNDO step 3).
      PhotoModel? photo;
      for (final p in app.photosFor(widget.scope)) {
        if (p.id == assetId) {
          photo = p;
          break;
        }
      }
      if (!mounted) return;
      final restored = photo;
      setState(() {
        _canUndo = canUndo;
        if (restored != null) {
          final pos = _queue.indexWhere((p) => p.id == assetId);
          if (pos >= 0) {
            _queue.removeAt(pos);
            if (pos < _index) _index--;
          }
          _queue.insert(_index, restored);
          _swiperKey = UniqueKey();
        }
      });
      _showSnack(s.t('undone'));
    } finally {
      _busy = false;
    }
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
      );
  }

  void _openReview() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ReviewScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;
    final progress = app.progressFor(widget.scope);
    final marked = app.markedForDeletion.length;
    final title = switch (widget.scope) {
      MonthKey.all => s.t('allPhotos'),
      MonthKey.unknown => s.t('noDatePhotos'),
      _ => PhotoDates.monthLabel(widget.scope, app.languageCode),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: s.t('openDeletionList', {'n': marked}),
            onPressed: _openReview,
            icon: Badge(
              isLabelVisible: marked > 0,
              label: Text('$marked'),
              child: const Icon(Icons.delete_sweep_outlined),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _session == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_finished)
                      Text(
                        s.t('photoXofY', {
                          'x': math.min(progress.reviewed + 1, progress.total),
                          'y': progress.total,
                        }),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    const SizedBox(height: 6),
                    ReviewProgressBar(
                      done: progress.reviewed,
                      total: progress.total,
                      label: s.t('reviewedOf', {
                        'done': progress.reviewed,
                        'total': progress.total,
                      }),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _finished
                          ? _Finished(
                              s: s,
                              progress: progress,
                              marked: marked,
                              onOpenReview: _openReview,
                            )
                          : _buildSwiper(s),
                    ),
                    const SizedBox(height: 12),
                    SwipeButtons(
                      deleteLabel: s.t('delete'),
                      undoLabel: s.t('undo'),
                      keepLabel: s.t('keep'),
                      onDelete: _finished
                          ? null
                          : () => _swiper.swipe(CardSwiperDirection.left),
                      onKeep: _finished
                          ? null
                          : () => _swiper.swipe(CardSwiperDirection.right),
                      onUndo: _canUndo ? _undo : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      s.t('swipeHint'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSwiper(Strings s) {
    return CardSwiper(
      key: _swiperKey,
      controller: _swiper,
      cardsCount: _queue.length,
      initialIndex: _index,
      numberOfCardsDisplayed: math.min(2, _queue.length),
      isLoop: false,
      padding: EdgeInsets.zero,
      backCardOffset: const Offset(0, 16),
      allowedSwipeDirection: const AllowedSwipeDirection.only(
        left: true,
        right: true,
      ),
      onSwipe: _onSwipe,
      cardBuilder: (context, index, horizontalOffset, verticalOffset) {
        final photo = _queue[index];
        final date = photo.createdAt;
        return PhotoCard(
          photo: photo,
          horizontalOffset: horizontalOffset,
          keepLabel: s.t('keep'),
          deleteLabel: s.t('delete'),
          unknownDateLabel: s.t('unknownDate'),
          semanticLabel: date == null
              ? s.t('photoNoDate')
              : s.t('photoFrom', {
                  'date': PhotoDates.photoDate(
                    date,
                    AppScope.read(context).languageCode,
                  ),
                }),
        );
      },
    );
  }
}

class _Finished extends StatelessWidget {
  const _Finished({
    required this.s,
    required this.progress,
    required this.marked,
    required this.onOpenReview,
  });

  final Strings s;
  final GroupProgress progress;
  final int marked;
  final VoidCallback onOpenReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              progress.total == 0
                  ? Icons.photo_outlined
                  : Icons.task_alt,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              s.t(progress.total == 0 ? 'noPhotosInScope' : 'sessionComplete'),
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (progress.total > 0) ...[
              const SizedBox(height: 8),
              Text(
                s.t('sessionSummary', {
                  'keep': progress.keep,
                  'delete': progress.delete,
                }),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 20),
            if (marked > 0)
              FilledButton.icon(
                icon: const Icon(Icons.delete_sweep_outlined),
                label: Text(s.t('openDeletionList', {'n': marked})),
                onPressed: onOpenReview,
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.t('backToHome')),
            ),
          ],
        ),
      ),
    );
  }
}
