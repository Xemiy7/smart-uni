const MATRIC_REGEX = /^lcu\/(ug|pg)\/\d{2}\/\d{5}$/i;

function normalizeMatric(matric) {
  return matric?.toString().trim().toLowerCase() || '';
}

function parseMatric(matric) {
  const normalized = normalizeMatric(matric);
  const match = normalized.match(/^lcu\/(ug|pg)\/(\d{2})\/(\d{5})$/);
  if (!match) return null;
  return {
    programme: match[1],
    entryYear: match[2],
    personalId: match[3],
  };
}

function isValidMatric(matric) {
  return MATRIC_REGEX.test(normalizeMatric(matric));
}

function calculateLevelFromEntryYear(entryYearTwoDigit, now = new Date()) {
  const entryYear = 2000 + parseInt(entryYearTwoDigit, 10);
  let years = now.getFullYear() - entryYear;
  if (years < 1) years = 1;
  if (years > 8) years = 8;
  return String(years * 100);
}

function calculateLevelFromMatric(matric, now = new Date()) {
  const parsed = parseMatric(matric);
  if (!parsed) return null;
  return calculateLevelFromEntryYear(parsed.entryYear, now);
}

function getCurrentSemester(now = new Date()) {
  const month = now.getMonth() + 1;
  const day = now.getDate();

  const isFirstSemester =
    (month === 9 && day >= 10) ||
    (month >= 10 && month <= 11) ||
    (month === 12 && day <= 15);

  return isFirstSemester ? 'First Semester' : 'Second Semester';
}

module.exports = {
  normalizeMatric,
  parseMatric,
  isValidMatric,
  calculateLevelFromEntryYear,
  calculateLevelFromMatric,
  getCurrentSemester,
};
