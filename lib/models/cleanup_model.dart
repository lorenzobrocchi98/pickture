import 'photo_model.dart';

/// One review session for a scope (one month, or all photos).
class ReviewSession {
  const ReviewSession({
    required this.id,
    required this.scope,
    required this.startedAt,
    this.completedAt,
  });

  final String id;

  /// Month key (`2026-01`), [MonthKey.unknown] or [MonthKey.all].
  final String scope;
  final DateTime startedAt;
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;
}

/// One entry of the decision history. UNDO uses it to restore the previous
/// decision state (procedure §10).
class DecisionLogEntry {
  const DecisionLogEntry({
    required this.logId,
    required this.assetId,
    required this.sessionId,
    required this.previous,
    required this.next,
    required this.time,
  });

  final int logId;
  final String assetId;
  final String sessionId;
  final PhotoDecision previous;
  final PhotoDecision next;
  final DateTime time;
}

/// Result of one deletion request (procedure §11, steps 9–11).
class DeletionOutcome {
  const DeletionOutcome({
    required this.requested,
    required this.deleted,
    required this.notDeleted,
    required this.missing,
    this.errorMessage,
  });

  /// Identifiers sent to the operating system.
  final List<String> requested;

  /// Identifiers the operating system reported as deleted.
  final List<String> deleted;

  /// Identifiers sent but not reported as deleted (cancelled or failed).
  final List<String> notDeleted;

  /// Identifiers that no longer existed before the request (step 7).
  final List<String> missing;

  /// Error text when the request itself failed.
  final String? errorMessage;

  bool get cancelledOrFailedCompletely =>
      requested.isNotEmpty && deleted.isEmpty;

  bool get isPartial => deleted.isNotEmpty && notDeleted.isNotEmpty;

  /// Splits [requested] into deleted and not-deleted identifiers.
  ///
  /// Only identifiers that the operating system reported, and that were part
  /// of the request, count as deleted (procedure §11.1).
  factory DeletionOutcome.fromReport({
    required List<String> requested,
    required List<String> reportedDeleted,
    List<String> missing = const [],
    String? errorMessage,
  }) {
    final reported = reportedDeleted.toSet();
    final deleted = <String>[];
    final notDeleted = <String>[];
    for (final id in requested) {
      if (reported.contains(id)) {
        deleted.add(id);
      } else {
        notDeleted.add(id);
      }
    }
    return DeletionOutcome(
      requested: List.unmodifiable(requested),
      deleted: List.unmodifiable(deleted),
      notDeleted: List.unmodifiable(notDeleted),
      missing: List.unmodifiable(missing),
      errorMessage: errorMessage,
    );
  }
}

/// Numbers for the statistics screen (procedure §8.4).
class ReviewStats {
  const ReviewStats({
    required this.reviewed,
    required this.keep,
    required this.markedDelete,
    required this.deleted,
    required this.failedAttempts,
    required this.completedSessions,
    required this.months,
  });

  /// Photos with a KEEP or DELETE decision, plus photos already deleted.
  final int reviewed;
  final int keep;

  /// Photos marked DELETE that are still in the library.
  final int markedDelete;

  /// Photos that the operating system reported as deleted.
  final int deleted;

  /// Deletion attempts that the operating system did not confirm.
  final int failedAttempts;
  final int completedSessions;
  final List<GroupProgress> months;
}
