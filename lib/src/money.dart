/// Formatting and parsing of rupee amounts stored as paisa.
library;

/// 125050 -> "Rs 1,250.50", 125000 -> "Rs 1,250".
String formatPkr(int paisa) {
  final negative = paisa < 0;
  final abs = paisa.abs();
  final rupees = abs ~/ 100;
  final cents = abs % 100;
  final grouped = _groupThousands(rupees.toString());
  final text = cents == 0 ? 'Rs $grouped' : 'Rs $grouped.${cents.toString().padLeft(2, '0')}';
  return negative ? '-$text' : text;
}

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

final _amountPattern = RegExp(r'^\d+(\.\d{1,2})?$');

/// Parses user input like "1,250.5" into paisa (125050).
/// Returns null if the text is not a valid non-negative amount.
int? parseAmount(String input) {
  final text = input.trim().replaceAll(',', '');
  if (!_amountPattern.hasMatch(text)) return null;
  final parts = text.split('.');
  final rupees = int.parse(parts[0]);
  final paisa = parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0;
  return rupees * 100 + paisa;
}

/// Parses a percentage like "33.33" into basis points (3333).
int? parsePercent(String input) {
  final value = parseAmount(input);
  if (value == null || value > 10000) return null;
  return value;
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// 2026-12-02 -> "2 Dec 2026".
String formatDate(DateTime date) => '${date.day} ${_months[date.month - 1]} ${date.year}';
