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

  static const List<String> shortWeekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static String fullMonthName(int month) {
    return _fullMonths[(month - 1).clamp(0, 11)];
  }

  static String formatMonthYear(int year, int month) {
    return '${fullMonthName(month)} $year';
  }

  static String formatFullDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = fullMonthName(date.month);
    return '$day $month ${date.year}';
  }

  static String formatLongDate(DateTime date) => formatFullDate(date);

  static String formatDayMonth(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = _shortMonths[(date.month - 1).clamp(0, 11)];
    return '$day $month';
  }

  static String formatShortDate(DateTime date) {
    final dayMonth = formatDayMonth(date);
    final year = date.year.toString();
    return '$dayMonth $year';
  }

  static String formatDateWithTime(DateTime date) {
    final datePart = formatShortDate(date);
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$datePart, $hour:$minute';
  }
}
