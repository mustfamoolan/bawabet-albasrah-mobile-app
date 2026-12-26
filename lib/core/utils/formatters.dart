/// Shared formatting helpers for Bawabet Al-Basrah Mobile.
String formatUsd(num? amount) {
  final val = (amount ?? 0).toDouble();
  final negative = val < 0;
  final absVal = val.abs();
  final fixed = absVal.toStringAsFixed(2);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final decPart = parts[1];

  final buf = StringBuffer();
  for (int i = 0; i < intPart.length; i++) {
    final posFromRight = intPart.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write(',');
    }
    buf.write(intPart[i]);
  }
  return '${negative ? '-' : ''}\$${buf.toString()}.$decPart';
}

String formatShortDate(String? raw) {
  if (raw == null || raw.isEmpty) return '—';
  final clean = raw.trim();
  if (clean.length >= 10) return clean.substring(0, 10);
  return clean;
}
