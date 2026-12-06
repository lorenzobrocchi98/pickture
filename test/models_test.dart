import 'package:flutter_test/flutter_test.dart';
import 'package:pickture/models/cleanup_model.dart';
import 'package:pickture/models/photo_model.dart';

void main() {
  group('DeletionOutcome.fromReport', () {
    test('counts only identifiers that the system reported', () {
      final o = DeletionOutcome.fromReport(
        requested: ['1', '2', '3'],
        reportedDeleted: ['1', '3'],
      );
      expect(o.deleted, ['1', '3']);
      expect(o.notDeleted, ['2']);
      expect(o.isPartial, isTrue);
    });

    test('ignores reported identifiers that were not requested', () {
      final o = DeletionOutcome.fromReport(
        requested: ['1'],
        reportedDeleted: ['1', '99'],
      );
      expect(o.deleted, ['1']);
      expect(o.notDeleted, isEmpty);
    });

    test('a cancelled system dialog deletes nothing', () {
      final o = DeletionOutcome.fromReport(
        requested: ['1', '2'],
        reportedDeleted: const [],
      );
      expect(o.deleted, isEmpty);
      expect(o.notDeleted, ['1', '2']);
      expect(o.cancelledOrFailedCompletely, isTrue);
    });
  });

  test('PhotoDecision database values round trip', () {
    for (final d in PhotoDecision.values) {
      expect(PhotoDecision.fromDb(d.dbValue), d);
    }
    expect(PhotoDecision.fromDb(null), PhotoDecision.undecided);
  });

  test('GroupProgress numbers', () {
    const p = GroupProgress(key: '2026-01', total: 200, keep: 100, delete: 20);
    expect(p.reviewed, 120);
    expect(p.notReviewed, 80);
    expect(p.isComplete, isFalse);
    expect(p.fraction, closeTo(0.6, 1e-9));
  });
}
