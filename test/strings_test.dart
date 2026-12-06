import 'package:flutter_test/flutter_test.dart';
import 'package:pickture/utils/strings.dart';

void main() {
  final placeholder = RegExp(r'\{(\w+)\}');

  for (final code in Strings.supportedLanguages) {
    test('"$code" has every key with the same placeholders', () {
      final table = Strings.table(code)!;
      for (final key in Strings.keys) {
        expect(table.containsKey(key), isTrue, reason: 'missing "$key"');
        final en = placeholder
            .allMatches(Strings.table('en')![key]!)
            .map((m) => m[1])
            .toSet();
        final other =
            placeholder.allMatches(table[key]!).map((m) => m[1]).toSet();
        expect(other, en, reason: 'placeholders of "$key"');
      }
    });
  }

  test('replaces placeholders', () {
    const s = Strings('en');
    expect(s.t('reviewedOf', {'done': 120, 'total': 200}),
        '120 of 200 reviewed');
  });

  test('falls back to English, then to the key', () {
    const s = Strings('xx');
    expect(s.t('keep'), 'KEEP');
    expect(s.t('no_such_key'), 'no_such_key');
  });
}
