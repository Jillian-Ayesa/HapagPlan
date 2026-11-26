/// Formats a peso amount with a thousands separator, e.g. `₱1,500`.
String formatPeso(num amount) {
  final digits = amount.round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${amount < 0 ? '-' : ''}₱$buffer';
}

/// Formats an estimated cost, e.g. `approx. ₱280`. Costs are never exact, so
/// they are rounded to the nearest ₱5 below ₱100 and the nearest ₱10 above.
String formatApproxPeso(num amount) {
  return 'approx. ${formatPeso(roundApprox(amount))}';
}

/// Rounds an estimate the way [formatApproxPeso] does: to ₱5 below ₱100 and
/// to ₱10 from ₱100.
int roundApprox(num amount) {
  final step = amount < 100 ? 5 : 10;
  return (amount / step).round() * step;
}

/// Up to two initials from a name, e.g. "Ana Reyes" → "AR". Returns "?" for
/// an empty name.
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  final letters = parts.length == 1 ? [parts.first] : [parts.first, parts.last];
  return letters
      .map((p) => String.fromCharCode(p.runes.first).toUpperCase())
      .join();
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Short date, e.g. `Nov 23`.
String formatShortDate(DateTime date) =>
    '${_months[date.month - 1]} ${date.day}';

/// Week range from a Monday, e.g. `Nov 23 – 29` or `Nov 30 – Dec 6`.
String formatWeekRange(DateTime monday) {
  final sunday = DateTime(monday.year, monday.month, monday.day + 6);
  final end = sunday.month == monday.month
      ? '${sunday.day}'
      : formatShortDate(sunday);
  return '${formatShortDate(monday)} – $end';
}

/// Formats a duration in minutes, e.g. `45 min`, `1 hr`, `1 hr 30 min`.
String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours hr' : '$hours hr $rest min';
}
