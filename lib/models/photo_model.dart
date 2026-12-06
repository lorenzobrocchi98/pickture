/// Review decision for one photo (procedure §8.2).
enum PhotoDecision {
  keep,
  delete,
  undecided;

  /// Value stored in the database (procedure §13: KEEP, DELETE or UNDECIDED).
  String get dbValue {
    switch (this) {
      case PhotoDecision.keep:
        return 'KEEP';
      case PhotoDecision.delete:
        return 'DELETE';
      case PhotoDecision.undecided:
        return 'UNDECIDED';
    }
  }

  static PhotoDecision fromDb(String? value) {
    switch (value) {
      case 'KEEP':
        return PhotoDecision.keep;
      case 'DELETE':
        return PhotoDecision.delete;
      default:
        return PhotoDecision.undecided;
    }
  }
}

/// Lightweight reference to one photo in the operating-system library.
///
/// The app never copies photo data. It keeps only the asset identifier and
/// the creation date (procedure §13).
class PhotoModel {
  const PhotoModel({required this.id, required this.createdAt});

  /// Photo-library asset identifier.
  final String id;

  /// Creation date, or null when the library has no usable date.
  final DateTime? createdAt;

  /// Month key such as `2026-01`, or [MonthKey.unknown].
  String get monthKey => MonthKey.of(createdAt);

  @override
  bool operator ==(Object other) => other is PhotoModel && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Helpers for month keys used to group photos (procedure §12).
class MonthKey {
  MonthKey._();

  /// Key for photos without a usable creation date.
  static const String unknown = 'unknown';

  /// Key for a review of all accessible photos.
  static const String all = 'all';

  static String of(DateTime? date) {
    if (date == null) return unknown;
    final m = date.month.toString().padLeft(2, '0');
    return '${date.year}-$m';
  }

  /// First day of the month for a key, or null for special keys.
  static DateTime? toDate(String key) {
    final parts = key.split('-');
    if (parts.length != 2) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (y == null || m == null) return null;
    return DateTime(y, m);
  }
}

/// Review numbers for one group of photos (one month, or the whole library).
class GroupProgress {
  const GroupProgress({
    required this.key,
    required this.total,
    required this.keep,
    required this.delete,
  });

  final String key;
  final int total;
  final int keep;
  final int delete;

  int get reviewed => keep + delete;
  int get notReviewed => total - reviewed;
  bool get isComplete => total > 0 && reviewed >= total;
  double get fraction => total == 0 ? 0 : reviewed / total;
}
