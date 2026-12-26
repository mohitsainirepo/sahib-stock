class SahibFormat {
  SahibFormat._();

  static String qty(double value, {String unit = '', bool signed = false}) {
    final absVal = value.abs();
    final formatted = absVal % 1 == 0
        ? _addCommas(absVal.toInt().toString())
        : _addCommas(absVal.toStringAsFixed(2));
    final prefix = value < 0
        ? '-'
        : (signed && value > 0 ? '+' : '');
    return unit.isEmpty ? '$prefix$formatted' : '$prefix$formatted $unit';
  }

  static String percent(double value) {
    final prefix = value > 0 ? '+' : '';
    return '$prefix${value.toStringAsFixed(1)}%';
  }

  static String dateTime(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final mon = months[dt.month - 1];
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final min = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$day $mon ${dt.year}, $hour12:$min $period';
  }

  static String shortDate(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
  }

  static String _addCommas(String numStr) {
    final parts = numStr.split('.');
    final intPart = parts[0];
    if (intPart.length <= 3) return numStr;

    // Indian numbering format (e.g., 1,24,500)
    final lastThree = intPart.substring(intPart.length - 3);
    final rest = intPart.substring(0, intPart.length - 3);
    final buffer = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      buffer.write(rest[i]);
      final remaining = rest.length - i - 1;
      if (remaining > 0 && remaining % 2 == 0) {
        buffer.write(',');
      }
    }
    buffer.write(',');
    buffer.write(lastThree);
    if (parts.length > 1) {
      buffer.write('.');
      buffer.write(parts[1]);
    }
    return buffer.toString();
  }
}
