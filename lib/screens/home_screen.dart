import 'package:material_ui/material_ui.dart';

import '../models/photo_model.dart';
import '../services/app_controller.dart';
import '../utils/date_utils.dart';
import '../utils/strings.dart';
import '../widgets/progress_bar.dart';
import 'review_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';
import 'swipe_screen.dart';

/// Home screen (procedure §8.1).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('appName')),
        actions: [
          IconButton(
            tooltip: s.t('statisticsTitle'),
            icon: const Icon(Icons.bar_chart_outlined),
            onPressed: () => _push(context, const StatisticsScreen()),
          ),
          IconButton(
            tooltip: s.t('settingsTitle'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _push(context, const SettingsScreen()),
          ),
        ],
      ),
      body: SafeArea(child: _body(context, app, s)),
    );
  }

  Widget _body(BuildContext context, AppController app, Strings s) {
    switch (app.status) {
      case LibraryStatus.starting:
      case LibraryStatus.loading:
        return _Message(
          icon: null,
          title: s.t('loadingPhotos'),
        );
      case LibraryStatus.denied:
        return _Message(
          icon: Icons.photo_library_outlined,
          title: s.t('permissionTitle'),
          body: s.t('permissionBody'),
          actions: [
            FilledButton(
              onPressed: app.requestAccessAndLoad,
              child: Text(s.t('permissionAllow')),
            ),
            OutlinedButton(
              onPressed: app.openSystemSettings,
              child: Text(s.t('openSystemSettings')),
            ),
          ],
        );
      case LibraryStatus.error:
        return _Message(
          icon: Icons.error_outline,
          title: s.t('errorTitle'),
          body: app.errorMessage,
          actions: [
            FilledButton(
              onPressed: app.requestAccessAndLoad,
              child: Text(s.t('retry')),
            ),
          ],
        );
      case LibraryStatus.ready:
        if (app.photoCount == 0) {
          return RefreshIndicator(
            onRefresh: app.refreshLibrary,
            child: ListView(
              children: [
                if (app.isLimited) _LimitedAccessBanner(app: app, s: s),
                _Message(
                  scrollable: false,
                  icon: Icons.photo_outlined,
                  title: s.t('emptyLibraryTitle'),
                  body: s.t(
                    app.isLimited ? 'emptyLimitedBody' : 'emptyLibraryBody',
                  ),
                ),
              ],
            ),
          );
        }
        return _Library(app: app, s: s);
    }
  }

  static void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }
}

class _Library extends StatelessWidget {
  const _Library({required this.app, required this.s});

  final AppController app;
  final Strings s;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overall = app.progressFor(MonthKey.all);
    final marked = app.markedForDeletion.length;
    final keys = app.monthKeys;

    final children = <Widget>[
      if (app.isLimited) _LimitedAccessBanner(app: app, s: s),
      Card(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  _Figure(
                    value: overall.total,
                    label: s.t('accessiblePhotos'),
                  ),
                  _Figure(value: overall.reviewed, label: s.t('reviewed')),
                  _Figure(value: marked, label: s.t('markedDelete')),
                ],
              ),
              const SizedBox(height: 16),
              ReviewProgressBar(
                done: overall.reviewed,
                total: overall.total,
                label: s.t('reviewedOf', {
                  'done': overall.reviewed,
                  'total': overall.total,
                }),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.swipe),
                label: Text(
                  s.t(overall.reviewed == 0 ? 'startReview' : 'continueReview'),
                ),
                onPressed: overall.isComplete
                    ? null
                    : () => _openSwipe(context, MonthKey.all),
              ),
              if (marked > 0) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: Text(s.t('openDeletionList', {'n': marked})),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ReviewScreen(),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(s.t('byMonth'), style: theme.textTheme.titleMedium),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Text(s.t('selectMonthHint'), style: theme.textTheme.bodySmall),
      ),
    ];

    int? lastYear;
    for (final key in keys) {
      final year = PhotoDates.yearOf(key);
      if (year != lastYear || (year == null && key == MonthKey.unknown)) {
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: Text(
                year?.toString() ?? s.t('unknownDate'),
                style: theme.textTheme.titleLarge,
              ),
            ),
          ),
        );
        lastYear = year;
      }
      children.add(_MonthTile(app: app, s: s, monthKey: key));
    }
    children.add(const SizedBox(height: 24));

    return RefreshIndicator(
      onRefresh: app.refreshLibrary,
      child: ListView(children: children),
    );
  }

  void _openSwipe(BuildContext context, String scope) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SwipeScreen(scope: scope)),
    );
  }
}

class _MonthTile extends StatelessWidget {
  const _MonthTile({required this.app, required this.s, required this.monthKey});

  final AppController app;
  final Strings s;
  final String monthKey;

  @override
  Widget build(BuildContext context) {
    final p = app.progressFor(monthKey);
    final title = monthKey == MonthKey.unknown
        ? s.t('noDatePhotos')
        : PhotoDates.monthName(monthKey, app.languageCode);
    final detail = s.t('monthDetail', {
      'keep': p.keep,
      'delete': p.delete,
      'open': p.notReviewed,
    });

    return ListTile(
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          ReviewProgressBar(
            done: p.reviewed,
            total: p.total,
            height: 6,
            label: s.t('reviewedOf', {'done': p.reviewed, 'total': p.total}),
          ),
          const SizedBox(height: 2),
          Text(detail),
        ],
      ),
      trailing: p.isComplete
          ? Icon(Icons.check_circle, semanticLabel: s.t('monthComplete'))
          : const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SwipeScreen(scope: monthKey)),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$value', style: theme.textTheme.headlineSmall),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _LimitedAccessBanner extends StatelessWidget {
  const _LimitedAccessBanner({required this.app, required this.s});

  final AppController app;
  final Strings s;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: scheme.onSecondaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.t('limitedAccessBody'),
                    style: TextStyle(color: scheme.onSecondaryContainer),
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: app.manageLimitedSelection,
                  child: Text(s.t('selectMorePhotos')),
                ),
                TextButton(
                  onPressed: app.openSystemSettings,
                  child: Text(s.t('openSystemSettings')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.body,
    this.actions = const [],
    this.scrollable = true,
  });

  /// False when the message is already inside a scroll view.
  final bool scrollable;
  final IconData? icon;
  final String title;
  final String? body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final content = Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon == null)
              const CircularProgressIndicator()
            else
              Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(body!, textAlign: TextAlign.center),
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: actions,
              ),
            ],
          ],
        ),
    );
    return Center(
      child: scrollable ? SingleChildScrollView(child: content) : content,
    );
  }
}
