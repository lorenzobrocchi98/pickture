import 'package:flutter_test/flutter_test.dart';
import 'package:pickture/models/photo_model.dart';
import 'package:pickture/utils/date_utils.dart';

void main() {
  group('PhotoDates.fromEpochSeconds', () {
    test('returns null for a missing date', () {
      expect(PhotoDates.fromEpochSeconds(null), isNull);
      expect(PhotoDates.fromEpochSeconds(0), isNull);
      expect(PhotoDates.fromEpochSeconds(-5), isNull);
    });

    test('converts seconds to a date', () {
      final d = PhotoDates.fromEpochSeconds(1767225600)!; // 2026-01-01 UTC
      expect(d.toUtc().year, 2026);
    });
  });

  group('PhotoDates.groupByMonth', () {
    final photos = [
      PhotoModel(id: 'a', createdAt: DateTime(2026, 1, 20)),
      PhotoModel(id: 'b', createdAt: DateTime(2026, 3, 2)),
      const PhotoModel(id: 'c', createdAt: null),
      PhotoModel(id: 'd', createdAt: DateTime(2026, 1, 5)),
      PhotoModel(id: 'e', createdAt: DateTime(2025, 12, 31)),
    ];

    test('orders months newest first with unknown dates last', () {
      final groups = PhotoDates.groupByMonth(photos);
      expect(groups.keys.toList(),
          ['2026-03', '2026-01', '2025-12', MonthKey.unknown]);
    });

    test('orders photos inside a month oldest first', () {
      final groups = PhotoDates.groupByMonth(photos);
      expect(groups['2026-01']!.map((p) => p.id).toList(), ['d', 'a']);
    });

    test('keeps every photo exactly once', () {
      final groups = PhotoDates.groupByMonth(photos);
      final ids = groups.values.expand((g) => g).map((p) => p.id).toList();
      expect(ids.toSet(), {'a', 'b', 'c', 'd', 'e'});
      expect(ids.length, photos.length);
    });
  });

  test('sortByDate puts photos without a date last', () {
    final sorted = PhotoDates.sortByDate([
      const PhotoModel(id: 'x', createdAt: null),
      PhotoModel(id: 'y', createdAt: DateTime(2020)),
      PhotoModel(id: 'z', createdAt: DateTime(2024)),
    ]);
    expect(sorted.map((p) => p.id).toList(), ['z', 'y', 'x']);
  });

  test('MonthKey round trip', () {
    expect(MonthKey.of(DateTime(2026, 2, 14)), '2026-02');
    expect(MonthKey.of(null), MonthKey.unknown);
    expect(MonthKey.toDate('2026-02'), DateTime(2026, 2));
    expect(MonthKey.toDate(MonthKey.unknown), isNull);
  });
}
