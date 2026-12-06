import '../models/cleanup_model.dart';
import 'database_service.dart';
import 'photo_service.dart';

/// Runs the deletion procedure (procedure §11).
///
/// The screens do steps 1–6 (read, display, count, warn, confirm, allow
/// cancel). This service does steps 7–11 after the user confirms. The
/// controller then refreshes the library and the statistics (steps 12–13).
class CleanupService {
  CleanupService(this._photos, this._db);

  final PhotoService _photos;
  final DatabaseService _db;

  /// Number of existence checks that run at the same time.
  static const int _checkBatch = 50;

  /// Deletes exactly [confirmedIds] and nothing else.
  ///
  /// [monthKeys] maps each identifier to its month, for the statistics.
  Future<DeletionOutcome> deleteConfirmed(
    List<String> confirmedIds,
    Map<String, String> monthKeys,
  ) async {
    // Remove duplicates but keep the confirmed order.
    final ids = confirmedIds.toSet().toList();

    // Step 7: check that the selected assets still exist.
    final existing = <String>[];
    final missing = <String>[];
    for (var i = 0; i < ids.length; i += _checkBatch) {
      final chunk = ids.sublist(
        i,
        i + _checkBatch > ids.length ? ids.length : i + _checkBatch,
      );
      final found = await Future.wait(chunk.map(_photos.exists));
      for (var j = 0; j < chunk.length; j++) {
        (found[j] ? existing : missing).add(chunk[j]);
      }
    }

    // Steps 8–9: send the request and read the result.
    var reported = <String>[];
    String? error;
    if (existing.isNotEmpty) {
      try {
        reported = await _photos.deleteWithIds(existing);
      } catch (e) {
        // Do not hide a deletion failure (§11.1).
        error = e.toString();
      }
    }

    final outcome = DeletionOutcome.fromReport(
      requested: existing,
      reportedDeleted: reported,
      missing: missing,
      errorMessage: error,
    );

    // Steps 10–11: record successful, failed and unresolved deletions.
    await _db.recordDeletionOutcome(outcome, monthKeys);
    return outcome;
  }
}
