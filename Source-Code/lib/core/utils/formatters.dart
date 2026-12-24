/// Formatting helpers for currency, kWh, and dates.
abstract final class Formatters {
  static String currency(double amount, {String symbol = '₹'}) =>
      '$symbol${amount.toStringAsFixed(2)}';

  static String kwh(double value) => '${value.toStringAsFixed(1)} kWh';

  static String number(double value, [int decimals = 1]) =>
      value.toStringAsFixed(decimals);

  static String date(DateTime value) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  static String shortDate(DateTime value) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${value.day} ${months[value.month - 1]}';
  }

  static String percent(double value) => '${value.toStringAsFixed(0)}%';
}
