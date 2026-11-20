import 'package:intl/intl.dart';
import 'decimal_utils.dart';

class Formatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _compactCurrency = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 1,
  );

  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');

  /// Formats currency with Indian comma separators (e.g. ₹ 1,50,000.00).
  /// Preserves negative values cleanly (e.g. -₹ 568.00).
  static String currency(dynamic value) {
    final double amount = DecimalUtils.toDouble(value);
    if (amount < 0) {
      return '-₹${_currencyFormat.format(amount.abs()).replaceFirst('₹', '').trim()}';
    }
    return _currencyFormat.format(amount);
  }

  /// Compact currency for dashboard cards (e.g. ₹ 1.5L)
  static String compactCurrency(dynamic value) {
    final double amount = DecimalUtils.toDouble(value);
    return _compactCurrency.format(amount);
  }

  /// Formats quantity with unit (e.g. 50 Bags, -1 Nos)
  static String quantityWithUnit(dynamic qty, String? unit) {
    final double amount = DecimalUtils.toDouble(qty);
    final String unitStr = (unit != null && unit.isNotEmpty) ? ' $unit' : '';
    if (amount == amount.roundToDouble()) {
      return '${amount.toInt()}$unitStr';
    }
    return '${amount.toStringAsFixed(2)}$unitStr';
  }

  /// Formats simple number preserving negatives
  static String number(dynamic value) {
    final double amount = DecimalUtils.toDouble(value);
    if (amount == amount.roundToDouble()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2);
  }

  /// Formats dates safely from String or DateTime
  static String formatDate(dynamic date) {
    if (date == null) return '-';
    DateTime? dt;
    if (date is DateTime) {
      dt = date;
    } else if (date is String) {
      dt = DateTime.tryParse(date);
    }
    if (dt == null) return date.toString();
    return _dateFormat.format(dt.toLocal());
  }

  /// Formats date and time
  static String formatDateTime(dynamic date) {
    if (date == null) return '-';
    DateTime? dt;
    if (date is DateTime) {
      dt = date;
    } else if (date is String) {
      dt = DateTime.tryParse(date);
    }
    if (dt == null) return date.toString();
    return _dateTimeFormat.format(dt.toLocal());
  }

  /// Formats to yyyy-MM-dd for API payloads
  static String toApiDate(DateTime date) {
    return _apiDateFormat.format(date);
  }

  /// Formats currency with Dr / Cr accounting suffix
  static String currencyDrCr(double amount) {
    if (amount > 0.01) {
      return '${currency(amount)} Dr';
    } else if (amount < -0.01) {
      return '${currency(amount.abs())} Cr';
    }
    return currency(0);
  }
}
