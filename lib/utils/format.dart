/// Formatting helpers (no intl dependency).
library;

String _groupThousands(String digits) {
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
    b.write(digits[i]);
  }
  return b.toString();
}

/// Formats an ETB amount: `5,000 ETB`, `1,234.50 ETB`, `-350 ETB`.
/// Santim (cents) are shown only when the amount isn't whole.
/// With [signed], positive amounts get a leading `+`.
String formatEtb(double amount, {bool signed = false}) {
  final negative = amount < 0;
  final cents = (amount.abs() * 100).round();
  final whole = _groupThousands((cents ~/ 100).toString());
  final frac = cents % 100;
  final body = frac == 0 ? whole : '$whole.${frac.toString().padLeft(2, '0')}';
  final sign = negative ? '-' : (signed && cents > 0 ? '+' : '');
  return '$sign$body ETB';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// `5 Nov 2026, 14:07`
String formatDateTime(DateTime t) {
  final hh = t.hour.toString().padLeft(2, '0');
  final mm = t.minute.toString().padLeft(2, '0');
  return '${t.day} ${_months[t.month - 1]} ${t.year}, $hh:$mm';
}
