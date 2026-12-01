import 'package:flutter_cashier/core/utils/money.dart';
import 'package:flutter_cashier/core/utils/normalization.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('normalizeBarcode', () {
    test('trims spaces and removes hidden control and zero-width chars', () {
      expect(
        normalizeBarcode(' \r\n\t\u200B5449000000996\uFEFF\u00AD\x00 '),
        '5449000000996',
      );
      expect(normalizeBarcode('\u00A0 123456 \u00A0'), '123456');
    });

    test('returns null for null, empty, or hidden-character-only inputs', () {
      expect(normalizeBarcode(null), isNull);
      expect(normalizeBarcode(''), isNull);
      expect(normalizeBarcode('   \r\n\t\u200B\uFEFF  '), isNull);
    });
  });

  group('cleanProductName & normalizeProductName', () {
    test('collapses extra spaces and normalizes case', () {
      expect(cleanProductName('  Coca   Cola \t 330ml\n '), 'Coca Cola 330ml');
      expect(
        normalizeProductName('  COCA   cola\u200B 330ML  '),
        normalizeProductName('coca cola 330ml'),
      );
    });
  });

  group('Money', () {
    test('parses integer cents without floating-point rounding bugs', () {
      expect(Money.parseToCents('19.99'), 1999);
      expect(Money.parseToCents('12'), 1200);
      expect(Money.parseToCents('12.5'), 1250);
      expect(Money.parseToCents('.50'), 50);
      expect(Money.parseToCents(r' $4.05 '), 405);
      expect(Money.parseToCents('0.00'), 0);
    });

    test('rejects invalid or negative money strings', () {
      expect(Money.parseToCents(''), isNull);
      expect(Money.parseToCents('-1.00'), isNull);
      expect(Money.parseToCents('12.345'), isNull);
      expect(Money.parseToCents('abc'), isNull);
    });

    test('formats cents cleanly as integer math', () {
      expect(Money.format(1250), r'$12.50');
      expect(Money.format(5), r'$0.05');
      expect(Money.format(-50), r'-$0.50');
      expect(Money.formatInput(1999), '19.99');
    });

    test(
      'computeLineTotal handles whole and weighted milli-units in integers',
      () {
        expect(Money.computeLineTotal(150, 1000), 150);
        expect(Money.computeLineTotal(320, 1250), 400);
        expect(Money.computeLineTotal(199, 500), 100);
      },
    );

    test(
      'computeLineTotal handles whole and weighted milli-units in integers',
      () {
        expect(Money.computeLineTotal(150, 1000), 150);
        expect(Money.computeLineTotal(320, 1250), 400);
        expect(Money.computeLineTotal(199, 500), 100);
      },
    );
  });
}
