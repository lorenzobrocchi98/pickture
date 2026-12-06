import 'package:intl/intl.dart';

import '../models/photo_model.dart';

/// Date helpers for photo grouping and display.
///
/// Named `PhotoDates` so it does not clash with Flutter's `DateUtils`.
class PhotoDates {
  PhotoDates._();

  /// Converts a creation time in seconds to a date.
  ///
  /// Returns null when the value is missing or not usable (0 or negative is
  /// what libraries report for "no date").
  static DateTime? fromEpochSeconds(int? seconds) {
    if (seconds == null || seconds <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  }

  /// Sorts photos by date. Photos without a date go to the end.
  static List<PhotoModel> sortByDate(
    Iterable<PhotoModel> photos, {
    bool newestFirst = true,
  }) {
    final list = photos.toList();
    list.sort((a, b) {
      final da = a.createdAt;
      final db = b.createdAt;
      if (da == null && db == null) return a.id.compareTo(b.id);
      if (da == null) return 1;
      if (db == null) return -1;
      final c = newestFirst ? db.compareTo(da) : da.compareTo(db);
      return c != 0 ? c : a.id.compareTo(b.id);
    });
    return list;
  }

  /// Groups photos by year and month.
  ///
  /// The result keeps month keys newest first, with [MonthKey.unknown] last.
  /// Photos inside a month are oldest first, which is the review order.
  static Map<String, List<PhotoModel>> groupByMonth(
    Iterable<PhotoModel> photos,
  ) {
    final groups = <String, List<PhotoModel>>{};
    for (final p in sortByDate(photos, newestFirst: false)) {
      groups.putIfAbsent(p.monthKey, () => <PhotoModel>[]).add(p);
    }
    final keys = groups.keys.toList()..sort(compareMonthKeysNewestFirst);
    return {for (final k in keys) k: groups[k]!};
  }

  /// Orders month keys newest first, with [MonthKey.unknown] last.
  static int compareMonthKeysNewestFirst(String a, String b) {
    if (a == b) return 0;
    if (a == MonthKey.unknown) return 1;
    if (b == MonthKey.unknown) return -1;
    return b.compareTo(a); // `yyyy-MM` sorts correctly as text.
  }

  /// Year part of a month key, or null for special keys.
  static int? yearOf(String monthKey) => MonthKey.toDate(monthKey)?.year;

  /// "January 2026" in the given locale.
  static String monthLabel(String monthKey, String locale) {
    final date = MonthKey.toDate(monthKey);
    if (date == null) return monthKey;
    return _capitalise(DateFormat.yMMMM(locale).format(date));
  }

  /// "January" in the given locale.
  static String monthName(String monthKey, String locale) {
    final date = MonthKey.toDate(monthKey);
    if (date == null) return monthKey;
    return _capitalise(DateFormat.MMMM(locale).format(date));
  }

  static String _capitalise(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  /// "12 Jan 2026" in the given locale.
  static String photoDate(DateTime date, String locale) =>
      DateFormat.yMMMd(locale).format(date);
}
