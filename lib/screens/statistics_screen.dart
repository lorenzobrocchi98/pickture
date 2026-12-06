import 'package:material_ui/material_ui.dart';

import '../models/cleanup_model.dart';
import '../models/photo_model.dart';
import '../services/app_controller.dart';
import '../utils/date_utils.dart';
import '../utils/strings.dart';
import '../widgets/progress_bar.dart';

/// Statistics screen (procedure §8.4).
///
/// A photo counts as deleted only after the operating system reports a
/// successful deletion. Selected photos are never shown as deleted photos.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  Future<ReviewStats>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= AppScope.read(context).loadStats();
  }

  Future<void> _reload() async {
    final future = AppScope.read(context).loadStats();
    setState(() => _future = future);
    await future;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.strings;

    return Scaffold(
      appBar: AppBar(title: Text(s.t('statisticsTitle'))),
      body: SafeArea(
        child: FutureBuilder<ReviewStats>(
          future: _future,
          builder: (context, snapshot) {
            final stats = snapshot.data;
            if (stats == null) {
              return Center(
                child: snapshot.hasError
                    ? Text(s.t('resultError', {'error': snapshot.error!}))
                    : const CircularProgressIndicator(),
              );
            }
            return RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _StatTile(
                    icon: Icons.visibility_outlined,
                    label: s.t('statReviewed'),
                    value: stats.reviewed,
                  ),
                  _StatTile(
                    icon: Icons.check_circle_outline,
                    label: s.t('statKeep'),
                    value: stats.keep,
                  ),
                  _StatTile(
                    icon: Icons.delete_outline,
                    label: s.t('statMarkedDelete'),
                    value: stats.markedDelete,
                  ),
                  _StatTile(
                    icon: Icons.delete_forever_outlined,
                    label: s.t('statDeleted'),
                    value: stats.deleted,
                  ),
                  _StatTile(
                    icon: Icons.report_gmailerrorred_outlined,
                    label: s.t('statNotConfirmed'),
                    value: stats.failedAttempts,
                  ),
                  _StatTile(
                    icon: Icons.task_alt,
                    label: s.t('statSessions'),
                    value: stats.completedSessions,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    s.t('monthlyProgress'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (stats.months.isEmpty) Text(s.t('noMonths')),
                  for (final m in stats.months) _MonthRow(app, s, m),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(
          '$value',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
    );
  }
}

class _MonthRow extends StatelessWidget {
  const _MonthRow(this.app, this.s, this.progress);

  final AppController app;
  final Strings s;
  final GroupProgress progress;

  @override
  Widget build(BuildContext context) {
    final key = progress.key;
    final name = key == MonthKey.unknown
        ? s.t('noDatePhotos')
        : PhotoDates.monthLabel(key, app.languageCode);
    final deleted = app.deletedInMonth(key);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          ReviewProgressBar(
            done: progress.reviewed,
            total: progress.total,
            height: 6,
            label: s.t('monthStats', {
              'done': progress.reviewed,
              'total': progress.total,
              'keep': progress.keep,
              'delete': progress.delete,
              'deleted': deleted,
            }),
          ),
        ],
      ),
    );
  }
}
