/// Helper pemformatan tanggal bahasa Indonesia untuk Modul 4 (Monitoring Tanaman).
///
/// Dibuat secara mandiri tanpa dependensi package eksternal `intl`
/// untuk mematuhi aturan zero additional package pada `pubspec.yaml`.
class MonitoringDateHelper {
  MonitoringDateHelper._();

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _fullMonths = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  /// Singkatan nama hari bahasa Indonesia dimulai dari Senin (Sen-Min).
  static const List<String> shortWeekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  /// Nama bulan lengkap bahasa Indonesia untuk indeks 1..12 ("Januari".."Desember").
  static String fullMonthName(int month) {
    return _fullMonths[(month - 1).clamp(0, 11)];
  }

  /// Memformat bulan dan tahun: "November 2026".
  static String formatMonthYear(int year, int month) {
    return '${fullMonthName(month)} $year';
  }

  /// Memformat tanggal lengkap untuk label aksesibilitas: "02 November 2026".
  static String formatFullDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = fullMonthName(date.month);
    return '$day $month ${date.year}';
  }

  /// Alias pemformatan tanggal panjang bahasa Indonesia: "06 Oktober 2026".
  static String formatLongDate(DateTime date) => formatFullDate(date);

  /// Memformat [date] menjadi format singkat hari dan bulan: "06 Okt"
  static String formatDayMonth(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _shortMonths[(date.month - 1).clamp(0, 11)];
    return '$day $month';
  }

  /// Memformat [date] menjadi format singkat sesuai CSS Figma: "06 Okt 2026"
  static String formatShortDate(DateTime date) {
    final dayMonth = formatDayMonth(date);
    final year = date.year.toString();
    return '$dayMonth $year';
  }

  /// Memformat [date] menjadi format tanggal dan jam sesuai CSS Figma: "06 Okt 2026, 14:20"
  static String formatDateWithTime(DateTime date) {
    final datePart = formatShortDate(date);
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$datePart, $hour:$minute';
  }
}
