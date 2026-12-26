const {
  normalizeMatric,
  parseMatric,
  isValidMatric,
  calculateLevelFromEntryYear,
  calculateLevelFromMatric,
  getCurrentSemester,
} = require('../utils/matricUtils');

describe('matric numbers', () => {
  test('normalizes case and whitespace', () => {
    expect(normalizeMatric('  LCU/UG/22/23494 ')).toBe('lcu/ug/22/23494');
    expect(normalizeMatric(undefined)).toBe('');
  });

  test.each([
    ['lcu/ug/22/23494', true],
    ['LCU/PG/19/00001', true],
    ['lcu/ug/22/2349', false],
    ['lcu/hnd/22/23494', false],
    ['xyz/ug/22/23494', false],
    ['', false],
  ])('isValidMatric(%p) is %p', (matric, expected) => {
    expect(isValidMatric(matric)).toBe(expected);
  });

  test('parses the parts of a valid matric number', () => {
    expect(parseMatric('lcu/pg/21/12345')).toEqual({
      programme: 'pg',
      entryYear: '21',
      personalId: '12345',
    });
    expect(parseMatric('not a matric')).toBeNull();
  });
});

describe('student level', () => {
  const sept2026 = new Date(2026, 8, 20);

  test('is 100 per year since entry', () => {
    expect(calculateLevelFromEntryYear('22', sept2026)).toBe('400');
    expect(calculateLevelFromMatric('lcu/ug/24/12345', sept2026)).toBe('200');
  });

  test('is at least 100 and at most 800', () => {
    expect(calculateLevelFromEntryYear('26', sept2026)).toBe('100');
    expect(calculateLevelFromEntryYear('27', sept2026)).toBe('100');
    expect(calculateLevelFromEntryYear('05', sept2026)).toBe('800');
  });

  test('is null for an invalid matric number', () => {
    expect(calculateLevelFromMatric('bad', sept2026)).toBeNull();
  });
});

describe('current semester', () => {
  test.each([
    [new Date(2026, 8, 9), 'Second Semester'],
    [new Date(2026, 8, 10), 'First Semester'],
    [new Date(2026, 10, 30), 'First Semester'],
    [new Date(2026, 11, 15), 'First Semester'],
    [new Date(2026, 11, 16), 'Second Semester'],
    [new Date(2027, 2, 1), 'Second Semester'],
  ])('%p is in the %s', (date, expected) => {
    expect(getCurrentSemester(date)).toBe(expected);
  });
});
