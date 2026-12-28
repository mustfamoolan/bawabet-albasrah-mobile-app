/// Shared formatting helpers for Bawabet Al-Basrah Mobile.
bool _globalHideDecimals = false;

bool getGlobalHideDecimals() => _globalHideDecimals;

void setGlobalHideDecimals(bool hide) {
  _globalHideDecimals = hide;
}

String formatUsd(num? amount) {
  final raw = (amount ?? 0).toDouble();
  final val = _globalHideDecimals ? raw.roundToDouble() : raw;
  final negative = val < 0;
  final absVal = val.abs();
  final fixed = _globalHideDecimals ? absVal.toStringAsFixed(0) : absVal.toStringAsFixed(2);
  final parts = fixed.split('.');
  final intPart = parts[0];
  final decPart = parts.length > 1 ? parts[1] : '';

  final buf = StringBuffer();
  for (int i = 0; i < intPart.length; i++) {
    final posFromRight = intPart.length - i;
    if (i > 0 && posFromRight % 3 == 0) {
      buf.write(',');
    }
    buf.write(intPart[i]);
  }
  final suffix = decPart.isNotEmpty ? '.$decPart' : '';
  return '${negative ? '-' : ''}\$${buf.toString()}$suffix';
}

String formatShortDate(String? raw) {
  if (raw == null || raw.isEmpty) return '—';
  final clean = raw.trim();
  if (clean.length >= 10) return clean.substring(0, 10);
  return clean;
}
