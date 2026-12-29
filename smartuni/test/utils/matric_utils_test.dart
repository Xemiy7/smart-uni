import 'package:flutter_test/flutter_test.dart';
import 'package:smartuni/utils/matric_utils.dart';

void main() {
  group('MatricUtils.parse', () {
    test('reads the parts of a valid matric number', () {
      final parts = MatricUtils.parse('LCU/UG/22/23494')!;
      expect(parts.programme, 'ug');
      expect(parts.entryYear, '22');
      expect(parts.personalId, '23494');
      expect(parts.fullMatric, 'lcu/ug/22/23494');
    });

    test('ignores surrounding spaces', () {
      expect(MatricUtils.parse('  lcu/pg/19/00001 ')?.programme, 'pg');
    });

    for (final bad in [null, '', 'lcu/ug/22/2349', 'lcu/hnd/22/23494', 'xyz/ug/22/23494', 'lcu/ug/2022/23494']) {
      test('rejects ${bad == null ? 'null' : '"$bad"'}', () {
        expect(MatricUtils.parse(bad), isNull);
        if (bad != null) expect(MatricUtils.isValidMatric(bad), isFalse);
      });
    }
  });

  test('build produces a matric number that parse accepts', () {
    final matric = MatricUtils.build(programme: 'UG', entryYear: '24', personalId: '12345');
    expect(matric, 'lcu/ug/24/12345');
    expect(MatricUtils.isValidMatric(matric), isTrue);
  });

  test('isValidPersonalId needs exactly five digits', () {
    expect(MatricUtils.isValidPersonalId('12345'), isTrue);
    expect(MatricUtils.isValidPersonalId('1234'), isFalse);
    expect(MatricUtils.isValidPersonalId('12a45'), isFalse);
  });

  group('level', () {
    final sept2026 = DateTime(2026, 9, 20);

    test('is 100 per year since entry, between 100 and 800', () {
      expect(MatricUtils.calculateLevelFromEntryYear('22', now: sept2026), '400');
      expect(MatricUtils.calculateLevelFromEntryYear('26', now: sept2026), '100');
      expect(MatricUtils.calculateLevelFromEntryYear('05', now: sept2026), '800');
    });

    test('levelFromMatric matches the backend rule and is null for bad input', () {
      expect(MatricUtils.levelFromMatric('lcu/ug/24/12345', now: sept2026), '200');
      expect(MatricUtils.levelFromMatric('bad', now: sept2026), isNull);
    });

    test('formatLevelDisplay adds an L and handles missing values', () {
      expect(MatricUtils.formatLevelDisplay('400'), '400L');
      expect(MatricUtils.formatLevelDisplay('Level 300'), '300L');
      expect(MatricUtils.formatLevelDisplay(null), '—');
      expect(MatricUtils.formatLevelDisplay('abc'), '—');
    });
  });

  test('entryYearOptions lists 20 years, newest first, wrapping past 00', () {
    final options = MatricUtils.entryYearOptions(now: DateTime(2026, 1, 1));
    expect(options.length, 20);
    expect(options.first, '26');
    expect(options.last, '07');

    final early = MatricUtils.entryYearOptions(now: DateTime(2003, 1, 1));
    expect(early.take(5), ['03', '02', '01', '00', '99']);
  });

  group('currentSemester', () {
    final cases = {
      DateTime(2026, 9, 9): 'Second Semester',
      DateTime(2026, 9, 10): 'First Semester',
      DateTime(2026, 11, 30): 'First Semester',
      DateTime(2026, 12, 15): 'First Semester',
      DateTime(2026, 12, 16): 'Second Semester',
      DateTime(2027, 3, 1): 'Second Semester',
    };
    cases.forEach((date, expected) {
      test('${date.toIso8601String().substring(0, 10)} is in the $expected', () {
        expect(MatricUtils.currentSemester(date: date), expected);
      });
    });
  });
}
