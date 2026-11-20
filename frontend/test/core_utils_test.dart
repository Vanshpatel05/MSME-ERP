import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/utils/decimal_utils.dart';
import 'package:frontend/core/utils/formatters.dart';

void main() {
  group('DecimalUtils Tests', () {
    test('Correctly extracts double from regular numbers', () {
      expect(DecimalUtils.toDouble(100), 100.0);
      expect(DecimalUtils.toDouble(99.5), 99.5);
    });

    test('Correctly extracts double from numeric strings', () {
      expect(DecimalUtils.toDouble('1250.75'), 1250.75);
      expect(DecimalUtils.toDouble('-500.25'), -500.25);
    });

    test('Correctly extracts double from MongoDB Decimal128 map', () {
      final decimalMap = {'\$numberDecimal': '15500.50'};
      expect(DecimalUtils.toDouble(decimalMap), 15500.50);
    });

    test('CRITICAL: Accurately preserves negative quantities like -1 opening stock', () {
      final negativeDecimalMap = {'\$numberDecimal': '-1'};
      expect(DecimalUtils.toDouble(negativeDecimalMap), -1.0);
      expect(DecimalUtils.toDouble(-1), -1.0);
      expect(DecimalUtils.toDouble('-1.0'), -1.0);
    });

    test('Returns 0.0 for null or invalid inputs', () {
      expect(DecimalUtils.toDouble(null), 0.0);
      expect(DecimalUtils.toDouble('invalid_number'), 0.0);
    });
  });

  group('Formatters Tests', () {
    test('Formats currency with Indian comma separators', () {
      final formatted = Formatters.currency(150000);
      expect(formatted.contains('1,50,000'), isTrue);
      expect(formatted.contains('₹'), isTrue);
    });

    test('Formats negative currency correctly without silently zeroing', () {
      final formatted = Formatters.currency(-500);
      expect(formatted.startsWith('-'), isTrue);
      expect(formatted.contains('500'), isTrue);
    });

    test('Formats unit quantity preserving negative stock', () {
      expect(Formatters.quantityWithUnit(-1, 'Nos'), '-1 Nos');
      expect(Formatters.quantityWithUnit(50, 'Bags'), '50 Bags');
    });

    test('Formats dates cleanly', () {
      final dt = DateTime(2026, 10, 4);
      final formatted = Formatters.formatDate(dt);
      expect(formatted.contains('2026'), isTrue);
      expect(formatted.contains('Oct'), isTrue);
    });
  });
}
