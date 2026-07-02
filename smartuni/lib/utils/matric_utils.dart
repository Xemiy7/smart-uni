class MatricParts {
  const MatricParts({
    required this.programme,
    required this.entryYear,
    required this.personalId,
  });

  final String programme;
  final String entryYear;
  final String personalId;

  String get fullMatric => 'lcu/$programme/$entryYear/$personalId';
}

abstract final class MatricUtils {
  static const String prefix = 'lcu';
  static const List<String> programmes = ['ug', 'pg'];

  static List<String> entryYearOptions({DateTime? now}) {
    now ??= DateTime.now();
    final current = now.year % 100;
    return List.generate(
      20,
      (index) => ((current - index + 100) % 100).toString().padLeft(2, '0'),
    );
  }

  static MatricParts? parse(String? matric) {
    if (matric == null || matric.trim().isEmpty) return null;
    final match = RegExp(
      r'^lcu/(ug|pg)/(\d{2})/(\d{5})$',
      caseSensitive: false,
    ).firstMatch(matric.trim());
    if (match == null) return null;
    return MatricParts(
      programme: match.group(1)!.toLowerCase(),
      entryYear: match.group(2)!,
      personalId: match.group(3)!,
    );
  }

  static String build({
    required String programme,
    required String entryYear,
    required String personalId,
  }) {
    return 'lcu/${programme.toLowerCase()}/$entryYear/$personalId';
  }

  static bool isValidPersonalId(String value) => RegExp(r'^\d{5}$').hasMatch(value);

  static bool isValidMatric(String matric) => parse(matric) != null;

  static int entryYearFull(String entryYearTwoDigit) {
    return 2000 + int.parse(entryYearTwoDigit);
  }

  static String calculateLevelFromEntryYear(
    String entryYearTwoDigit, {
    DateTime? now,
  }) {
    now ??= DateTime.now();
    final entryYear = entryYearFull(entryYearTwoDigit);
    var years = now.year - entryYear;
    if (years < 1) years = 1;
    if (years > 8) years = 8;
    return (years * 100).toString();
  }

  static String? levelFromMatric(String? matric, {DateTime? now}) {
    final parts = parse(matric);
    if (parts == null) return null;
    return calculateLevelFromEntryYear(parts.entryYear, now: now);
  }

  static String formatLevelDisplay(String? level) {
    if (level == null || level.trim().isEmpty) return '—';
    final digits = level.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '—';
    return '${digits}L';
  }

  static String currentSemester({DateTime? date}) {
    date ??= DateTime.now();
    final month = date.month;
    final day = date.day;

    final isFirstSemester = (month == 9 && day >= 10) ||
        (month >= 10 && month <= 11) ||
        (month == 12 && day <= 15);

    return isFirstSemester ? 'First Semester' : 'Second Semester';
  }
}
