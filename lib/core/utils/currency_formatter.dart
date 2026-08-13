/// Formats a number using Indian digit grouping (last 3 digits, then
/// groups of 2), e.g. 850000 → "8,50,000", 1234567 → "12,34,567".
///
/// Handles negative values (e.g. -5000 → "-5,000") and decimals are
/// dropped — pass a whole-rupee amount, not paise.
String formatIndianCurrency(num amount) {
  final isNegative = amount < 0;
  final value = amount.abs().toStringAsFixed(0);

  if (value.length <= 3) {
    return isNegative ? '-$value' : value;
  }

  final lastThree = value.substring(value.length - 3);
  var other = value.substring(0, value.length - 3);

  final parts = <String>[];
  while (other.length > 2) {
    parts.insert(0, other.substring(other.length - 2));
    other = other.substring(0, other.length - 2);
  }
  if (other.isNotEmpty) {
    parts.insert(0, other);
  }

  final formatted = '${parts.join(',')},$lastThree';
  return isNegative ? '-$formatted' : formatted;
}
