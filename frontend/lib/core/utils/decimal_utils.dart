/// Utility to safely parse values that might come from MongoDB Decimal128,
/// numbers, numeric strings, or nulls.
class DecimalUtils {
  static double toDouble(dynamic value, [double defaultValue = 0.0]) {
    if (value == null) return defaultValue;

    if (value is num) return value.toDouble();

    // MongoDB Decimal128 format: { "$numberDecimal": "123.45" }
    if (value is Map) {
      if (value.containsKey(r'$numberDecimal')) {
        final val = value[r'$numberDecimal'];
        if (val is num) return val.toDouble();
        if (val is String) {
          final parsed = double.tryParse(val);
          if (parsed != null) return parsed;
        }
      }
    }

    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null) return parsed;
    }

    return defaultValue;
  }

  static int toInt(dynamic value, [int defaultValue = 0]) {
    return toDouble(value, defaultValue.toDouble()).round();
  }

  static String toDisplayString(dynamic value, {int fractionDigits = 2}) {
    final d = toDouble(value);
    if (d == d.roundToDouble()) {
      return d.toStringAsFixed(0);
    }
    return d.toStringAsFixed(fractionDigits);
  }
}
