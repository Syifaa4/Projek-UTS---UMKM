/// Awal hari ini (jam 00.00).
DateTime hariIni() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

/// Awal hari [n] hari yang lalu.
DateTime hariLalu(int n) => hariIni().subtract(Duration(days: n));

bool hariSama(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
