import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/cleanup_model.dart';
import '../models/photo_model.dart';

/// Local SQLite storage for review data (procedure §10 and §13).
///
/// The database stores photo references and decisions only. It never stores
/// photo data.
class DatabaseService {
  DatabaseService({this.fileName = 'pickture.db'});

  final String fileName;
  Database? _db;

  static const int _version = 1;

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('DatabaseService.open() was not called.');
    }
    return db;
  }

  Future<void> open() async {
    if (_db != null) return;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, fileName),
      version: _version,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        final batch = db.batch();
        // Current decision for each photo (procedure §13 table).
        batch.execute('''
          CREATE TABLE decisions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            asset_id TEXT NOT NULL UNIQUE,
            decision TEXT NOT NULL,
            bookmark INTEGER NOT NULL DEFAULT 0,
            session_id TEXT,
            decision_time TEXT NOT NULL,
            month_key TEXT
          )
        ''');
        // History of decisions, used by UNDO.
        batch.execute('''
          CREATE TABLE decision_log (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            asset_id TEXT NOT NULL,
            session_id TEXT NOT NULL,
            previous_decision TEXT NOT NULL,
            new_decision TEXT NOT NULL,
            log_time TEXT NOT NULL
          )
        ''');
        batch.execute(
          'CREATE INDEX idx_log_session ON decision_log(session_id, id)',
        );
        // Review sessions.
        batch.execute('''
          CREATE TABLE sessions (
            id TEXT PRIMARY KEY,
            scope TEXT NOT NULL,
            started_at TEXT NOT NULL,
            completed_at TEXT
          )
        ''');
        // Results reported by the operating system for deletion requests.
        batch.execute('''
          CREATE TABLE deletion_results (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            asset_id TEXT NOT NULL,
            status TEXT NOT NULL,
            month_key TEXT,
            result_time TEXT NOT NULL
          )
        ''');
        await batch.commit(noResult: true);
      },
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  // ---------------------------------------------------------------------------
  // Decisions
  // ---------------------------------------------------------------------------

  /// All saved decisions, by asset identifier.
  Future<Map<String, PhotoDecision>> loadDecisions() async {
    final rows = await _database.query(
      'decisions',
      columns: ['asset_id', 'decision'],
    );
    return {
      for (final r in rows)
        r['asset_id'] as String: PhotoDecision.fromDb(r['decision'] as String?),
    };
  }

  /// Saves a decision. When [sessionId] is given, the change is also written
  /// to the history so that UNDO can reverse it.
  Future<void> saveDecision({
    required String assetId,
    required PhotoDecision previous,
    required PhotoDecision next,
    required String monthKey,
    String? sessionId,
  }) async {
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      await _writeDecision(txn, assetId, next, monthKey, sessionId, now);
      if (sessionId != null) {
        await txn.insert('decision_log', {
          'asset_id': assetId,
          'session_id': sessionId,
          'previous_decision': previous.dbValue,
          'new_decision': next.dbValue,
          'log_time': now,
        });
      }
    });
  }

  /// Sets many decisions at once, without history (for example, "clear the
  /// deletion list").
  Future<void> saveDecisions(
    Map<String, PhotoDecision> decisions,
    Map<String, String> monthKeys,
  ) async {
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      for (final e in decisions.entries) {
        await _writeDecision(
          txn,
          e.key,
          e.value,
          monthKeys[e.key] ?? MonthKey.unknown,
          null,
          now,
        );
      }
    });
  }

  Future<void> _writeDecision(
    DatabaseExecutor ex,
    String assetId,
    PhotoDecision decision,
    String monthKey,
    String? sessionId,
    String time,
  ) async {
    if (decision == PhotoDecision.undecided) {
      await ex.delete('decisions', where: 'asset_id = ?', whereArgs: [assetId]);
      return;
    }
    await ex.insert(
      'decisions',
      {
        'asset_id': assetId,
        'decision': decision.dbValue,
        'bookmark': 0,
        'session_id': sessionId,
        'decision_time': time,
        'month_key': monthKey,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Last history entry of a session, or null.
  Future<DecisionLogEntry?> lastLogEntry(String sessionId) async {
    final rows = await _database.query(
      'decision_log',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return DecisionLogEntry(
      logId: r['id'] as int,
      assetId: r['asset_id'] as String,
      sessionId: r['session_id'] as String,
      previous: PhotoDecision.fromDb(r['previous_decision'] as String?),
      next: PhotoDecision.fromDb(r['new_decision'] as String?),
      time: DateTime.parse(r['log_time'] as String),
    );
  }

  /// Reverses one history entry: restores the previous decision and removes
  /// the entry (procedure §10, UNDO).
  Future<void> undo(DecisionLogEntry entry, String monthKey) async {
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      await _writeDecision(
        txn,
        entry.assetId,
        entry.previous,
        monthKey,
        entry.sessionId,
        now,
      );
      await txn.delete(
        'decision_log',
        where: 'id = ?',
        whereArgs: [entry.logId],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Sessions
  // ---------------------------------------------------------------------------

  /// The open (not completed) session for a scope, or a new one.
  Future<ReviewSession> openOrCreateSession(String scope) async {
    final rows = await _database.query(
      'sessions',
      where: 'scope = ? AND completed_at IS NULL',
      whereArgs: [scope],
      orderBy: 'started_at DESC',
      limit: 1,
    );
    if (rows.isNotEmpty) return _sessionFromRow(rows.first);
    final session = ReviewSession(
      id: _newId(),
      scope: scope,
      startedAt: DateTime.now(),
    );
    await _database.insert('sessions', {
      'id': session.id,
      'scope': session.scope,
      'started_at': session.startedAt.toIso8601String(),
      'completed_at': null,
    });
    return session;
  }

  Future<void> completeSession(String sessionId) async {
    await _database.update(
      'sessions',
      {'completed_at': DateTime.now().toIso8601String()},
      where: 'id = ? AND completed_at IS NULL',
      whereArgs: [sessionId],
    );
  }

  /// Marks a session as open again (for example after UNDO on a completed
  /// session).
  Future<void> reopenSession(String sessionId) async {
    await _database.update(
      'sessions',
      {'completed_at': null},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }

  Future<int> countCompletedSessions() async {
    final r = await _database.rawQuery(
      'SELECT COUNT(*) AS n FROM sessions WHERE completed_at IS NOT NULL',
    );
    return Sqflite.firstIntValue(r) ?? 0;
  }

  ReviewSession _sessionFromRow(Map<String, Object?> r) => ReviewSession(
        id: r['id'] as String,
        scope: r['scope'] as String,
        startedAt: DateTime.parse(r['started_at'] as String),
        completedAt: r['completed_at'] == null
            ? null
            : DateTime.parse(r['completed_at'] as String),
      );

  static final Random _random = Random();

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(0x7fffffff)}';

  // ---------------------------------------------------------------------------
  // Deletion results
  // ---------------------------------------------------------------------------

  /// Records the result of a deletion request (procedure §11, steps 10–11).
  ///
  /// Deleted and missing photos lose their decision rows, because the asset
  /// identifiers are no longer valid. Photos that were not deleted keep their
  /// DELETE decision, so the user can try again.
  Future<void> recordDeletionOutcome(
    DeletionOutcome outcome,
    Map<String, String> monthKeys,
  ) async {
    final now = DateTime.now().toIso8601String();
    await _database.transaction((txn) async {
      Future<void> record(String id, String status) => txn.insert(
            'deletion_results',
            {
              'asset_id': id,
              'status': status,
              'month_key': monthKeys[id] ?? MonthKey.unknown,
              'result_time': now,
            },
          );

      for (final id in outcome.deleted) {
        await record(id, 'DELETED');
        await _forgetAsset(txn, id);
      }
      for (final id in outcome.missing) {
        await record(id, 'MISSING');
        await _forgetAsset(txn, id);
      }
      for (final id in outcome.notDeleted) {
        await record(id, 'NOT_DELETED');
      }
    });
  }

  Future<void> _forgetAsset(DatabaseExecutor ex, String id) async {
    await ex.delete('decisions', where: 'asset_id = ?', whereArgs: [id]);
    await ex.delete('decision_log', where: 'asset_id = ?', whereArgs: [id]);
  }

  /// Number of photos deleted per month key (successful deletions only).
  Future<Map<String, int>> deletedPerMonth() async {
    final rows = await _database.rawQuery(
      "SELECT month_key, COUNT(DISTINCT asset_id) AS n FROM deletion_results "
      "WHERE status = 'DELETED' GROUP BY month_key",
    );
    return {
      for (final r in rows)
        (r['month_key'] as String?) ?? MonthKey.unknown: r['n'] as int,
    };
  }

  Future<int> countDeletionAttemptsNotConfirmed() async {
    final r = await _database.rawQuery(
      "SELECT COUNT(*) AS n FROM deletion_results WHERE status = 'NOT_DELETED'",
    );
    return Sqflite.firstIntValue(r) ?? 0;
  }

  // ---------------------------------------------------------------------------
  // Reset
  // ---------------------------------------------------------------------------

  /// Removes all review data. Photos are not changed.
  Future<void> resetAll() async {
    await _database.transaction((txn) async {
      await txn.delete('decisions');
      await txn.delete('decision_log');
      await txn.delete('sessions');
      await txn.delete('deletion_results');
    });
  }
}
