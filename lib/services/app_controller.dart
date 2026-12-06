import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cleanup_model.dart';
import '../models/photo_model.dart';
import '../utils/date_utils.dart';
import '../utils/strings.dart';
import 'cleanup_service.dart';
import 'database_service.dart';
import 'photo_service.dart';

/// State of the photo library as seen by the app.
enum LibraryStatus { starting, loading, ready, denied, error }

/// Central application state. Screens read it through [AppScope].
class AppController extends ChangeNotifier {
  AppController({PhotoService? photoService, DatabaseService? database})
      : photoService = photoService ?? PhotoService(),
        _db = database ?? DatabaseService();

  final PhotoService photoService;
  final DatabaseService _db;
  late final CleanupService _cleanup = CleanupService(photoService, _db);

  static const String _prefTheme = 'theme_mode';
  static const String _prefLanguage = 'language';

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------

  ThemeMode themeMode = ThemeMode.system;
  String languageCode = 'en';
  Strings get strings => Strings(languageCode);

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTheme, mode.name);
  }

  Future<void> setLanguage(String code) async {
    if (!Strings.supportedLanguages.contains(code)) return;
    languageCode = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefLanguage, code);
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString(_prefTheme);
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == theme,
      orElse: () => ThemeMode.system,
    );
    final deviceLanguage =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final saved = prefs.getString(_prefLanguage);
    languageCode = saved ??
        (Strings.supportedLanguages.contains(deviceLanguage)
            ? deviceLanguage
            : 'en');
  }

  // ---------------------------------------------------------------------------
  // Library
  // ---------------------------------------------------------------------------

  LibraryStatus status = LibraryStatus.starting;
  PermissionState? permission;
  String? errorMessage;

  /// True when the user granted access to selected photos only.
  bool get isLimited => permission == PermissionState.limited;

  List<PhotoModel> _photos = const [];
  List<PhotoModel> _allNewestFirst = const [];
  Map<String, List<PhotoModel>> _months = const {};
  Map<String, PhotoDecision> _decisions = {};
  Map<String, int> _deletedPerMonth = {};

  int get photoCount => _photos.length;

  /// Month keys, newest first, with photos without a date last.
  List<String> get monthKeys => _months.keys.toList(growable: false);

  /// Starts the app: settings, database, permission and photos.
  Future<void> init() async {
    await _loadSettings();
    notifyListeners();
    try {
      await _db.open();
      _decisions = await _db.loadDecisions();
      _deletedPerMonth = await _db.deletedPerMonth();
    } catch (e) {
      status = LibraryStatus.error;
      errorMessage = e.toString();
      notifyListeners();
      return;
    }
    await requestAccessAndLoad();
  }

  /// Requests photo access, then loads the accessible photos.
  Future<void> requestAccessAndLoad() async {
    try {
      permission = await photoService.requestPermission();
    } catch (e) {
      status = LibraryStatus.error;
      errorMessage = e.toString();
      notifyListeners();
      return;
    }
    if (permission!.hasAccess) {
      await refreshLibrary();
    } else {
      status = LibraryStatus.denied;
      notifyListeners();
    }
  }

  /// Reads the library again (procedure §11 step 12).
  Future<void> refreshLibrary() async {
    status = LibraryStatus.loading;
    notifyListeners();
    try {
      _setPhotos(await photoService.loadPhotos());
      status = LibraryStatus.ready;
      errorMessage = null;
    } catch (e) {
      status = LibraryStatus.error;
      errorMessage = e.toString();
    }
    notifyListeners();
  }

  void _setPhotos(List<PhotoModel> photos) {
    _photos = List.unmodifiable(photos);
    _allNewestFirst =
        List.unmodifiable(PhotoDates.sortByDate(photos, newestFirst: true));
    _months = PhotoDates.groupByMonth(photos);
  }

  Future<void> openSystemSettings() => photoService.openSystemSettings();

  /// Lets the user change a limited selection, then reloads.
  Future<void> manageLimitedSelection() async {
    try {
      await photoService.presentLimitedPicker();
    } finally {
      await refreshLibrary();
    }
  }

  /// Photos of a review scope, in review order.
  List<PhotoModel> photosFor(String scope) {
    if (scope == MonthKey.all) return _allNewestFirst;
    return _months[scope] ?? const [];
  }

  PhotoDecision decisionOf(String id) =>
      _decisions[id] ?? PhotoDecision.undecided;

  /// Review numbers for a scope (procedure §12).
  GroupProgress progressFor(String scope) {
    var keep = 0;
    var delete = 0;
    final photos = photosFor(scope);
    for (final p in photos) {
      switch (decisionOf(p.id)) {
        case PhotoDecision.keep:
          keep++;
        case PhotoDecision.delete:
          delete++;
        case PhotoDecision.undecided:
          break;
      }
    }
    return GroupProgress(
      key: scope,
      total: photos.length,
      keep: keep,
      delete: delete,
    );
  }

  int deletedInMonth(String monthKey) => _deletedPerMonth[monthKey] ?? 0;

  // ---------------------------------------------------------------------------
  // Decisions and sessions
  // ---------------------------------------------------------------------------

  /// Serialises database writes so that UNDO always sees every earlier write.
  Future<void> _writeQueue = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _writeQueue.then((_) => operation());
    _writeQueue = result.then<void>(
      (_) {},
      onError: (Object e, StackTrace s) {
        debugPrint('Pickture database error: $e');
      },
    );
    return result;
  }

  Future<ReviewSession> openSession(String scope) =>
      _serial(() => _db.openOrCreateSession(scope));

  Future<void> completeSession(String sessionId) =>
      _serial(() => _db.completeSession(sessionId));

  Future<void> reopenSession(String sessionId) =>
      _serial(() => _db.reopenSession(sessionId));

  /// Sets a review decision. This never deletes a photo (procedure §3.3).
  ///
  /// With a [sessionId], the change can be reversed with [undoLast].
  /// Returns false when the decision could not be saved.
  Future<bool> decide(
    PhotoModel photo,
    PhotoDecision decision, {
    String? sessionId,
  }) async {
    final previous = decisionOf(photo.id);
    _setDecision(photo.id, decision);
    notifyListeners();
    try {
      await _serial(
        () => _db.saveDecision(
          assetId: photo.id,
          previous: previous,
          next: decision,
          monthKey: photo.monthKey,
          sessionId: sessionId,
        ),
      );
      return true;
    } catch (e) {
      // Keep memory and database consistent.
      _setDecision(photo.id, previous);
      notifyListeners();
      return false;
    }
  }

  /// Reverses the last decision of a session (procedure §10, UNDO).
  ///
  /// Returns the asset identifier of the restored photo, or null when there
  /// is nothing to undo.
  Future<String?> undoLast(String sessionId) {
    return _serial(() async {
      final entry = await _db.lastLogEntry(sessionId);
      if (entry == null) return null;
      final monthKey = _photoById(entry.assetId)?.monthKey ?? MonthKey.unknown;
      await _db.undo(entry, monthKey);
      _setDecision(entry.assetId, entry.previous);
      notifyListeners();
      return entry.assetId;
    });
  }

  /// True when the session has a decision that UNDO can reverse.
  Future<bool> canUndo(String sessionId) =>
      _serial(() async => await _db.lastLogEntry(sessionId) != null);

  void _setDecision(String id, PhotoDecision decision) {
    if (decision == PhotoDecision.undecided) {
      _decisions.remove(id);
    } else {
      _decisions[id] = decision;
    }
  }

  PhotoModel? _photoById(String id) {
    for (final p in _photos) {
      if (p.id == id) return p;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Deletion list
  // ---------------------------------------------------------------------------

  /// Accessible photos with the DELETE decision, newest first.
  List<PhotoModel> get markedForDeletion => _allNewestFirst
      .where((p) => decisionOf(p.id) == PhotoDecision.delete)
      .toList(growable: false);

  /// Removes a photo from the deletion list by marking it KEEP.
  Future<bool> removeFromDeletion(PhotoModel photo) =>
      decide(photo, PhotoDecision.keep);

  /// Returns every photo in the deletion list to "not reviewed".
  Future<void> clearDeletionList() async {
    final photos = markedForDeletion;
    for (final p in photos) {
      _decisions.remove(p.id);
    }
    notifyListeners();
    await _serial(
      () => _db.saveDecisions(
        {for (final p in photos) p.id: PhotoDecision.undecided},
        {for (final p in photos) p.id: p.monthKey},
      ),
    );
  }

  /// Deletes exactly the confirmed photos (procedure §11, steps 7–13).
  Future<DeletionOutcome> deleteConfirmed(List<PhotoModel> confirmed) async {
    final outcome = await _serial(
      () => _cleanup.deleteConfirmed(
        confirmed.map((p) => p.id).toList(),
        {for (final p in confirmed) p.id: p.monthKey},
      ),
    );
    for (final id in [...outcome.deleted, ...outcome.missing]) {
      _decisions.remove(id);
    }
    _deletedPerMonth = await _db.deletedPerMonth();
    await refreshLibrary();
    return outcome;
  }

  // ---------------------------------------------------------------------------
  // Statistics and reset
  // ---------------------------------------------------------------------------

  /// Statistics from confirmed results only (procedure §8.4).
  Future<ReviewStats> loadStats() async {
    await _writeQueue;
    final completed = await _db.countCompletedSessions();
    final failed = await _db.countDeletionAttemptsNotConfirmed();
    _deletedPerMonth = await _db.deletedPerMonth();

    final all = progressFor(MonthKey.all);
    final deleted = _deletedPerMonth.values.fold<int>(0, (a, b) => a + b);
    return ReviewStats(
      reviewed: all.reviewed + deleted,
      keep: all.keep,
      markedDelete: all.delete,
      deleted: deleted,
      failedAttempts: failed,
      completedSessions: completed,
      months: [for (final k in monthKeys) progressFor(k)],
    );
  }

  /// Removes all saved review data. Photos are not changed.
  Future<void> resetProgress() async {
    await _serial(() => _db.resetAll());
    _decisions = {};
    _deletedPerMonth = {};
    notifyListeners();
  }
}

/// Makes the [AppController] available to all screens.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Reads the controller and rebuilds when it changes.
  static AppController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Reads the controller without a rebuild dependency.
  static AppController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
