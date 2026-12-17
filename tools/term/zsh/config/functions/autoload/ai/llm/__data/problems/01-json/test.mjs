// Tests of the JSON problem, run in the sandbox next to answer.json. Each rule
// is its own test. The last line of stdout is the result: {"passed":n,"total":n}
// The file runs alone in the sandbox, so it imports no dependency
import fs from 'node:fs';

const TAGS = ['apple', 'pear', 'cherry', 'apricot', 'plum'];
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const { isArray } = Array;

/**
 * Convert a title to camelCase, with a lowercase first letter
 * @param {string} title - Title, like "Red Apple Pie"
 * @returns {string} The slug, like "redApplePie"
 */
function camelCase(title) {
  return title
    .split(/[^A-Za-z0-9]+/)
    .filter(Boolean)
    .map((word, index) => {
      const lower = word.toLowerCase();
      return index === 0 ? lower : lower[0].toUpperCase() + lower.slice(1);
    })
    .join('');
}

/**
 * Check that slugs are in alphabetical order, with the order of code units or
 * the order of the locale, as the statement does not choose
 * @param {string[]} slugs - Slugs in the order of the answer
 * @returns {boolean} Whether the slugs are sorted
 */
function isSorted(slugs) {
  const byCodeUnit = [...slugs].sort();
  const byLocale = [...slugs].sort((a, b) => a.localeCompare(b));
  return [byCodeUnit, byLocale].some((sorted) =>
    sorted.every((slug, index) => slug === slugs[index]),
  );
}

let document = null;
try {
  document = JSON.parse(fs.readFileSync('answer.json', 'utf8'));
} catch {
  document = null;
}

const isObject = (value) =>
  typeof value === 'object' && value !== null && !isArray(value);
const items = isObject(document) && isArray(document.data) ? document.data : [];
const everyItem = (check) =>
  items.length > 0 && items.every((item) => isObject(item) && check(item));

const tests = [
  () => isObject(document),
  () => isObject(document) && '_name' in document && 'data' in document,
  () => isObject(document) && UUID.test(document._name),
  () => items.length >= 3 && items.length <= 5,
  () =>
    everyItem(
      ({ title, slug }) =>
        typeof title === 'string' && slug === camelCase(title),
    ),
  () =>
    everyItem(
      ({ tags }) => isArray(tags) && tags.every((tag) => TAGS.includes(tag)),
    ),
  () =>
    everyItem(({ slug }) => typeof slug === 'string') &&
    isSorted(items.map(({ slug }) => slug)),
];

const passed = tests.filter((test) => {
  try {
    return test() === true;
  } catch {
    return false;
  }
}).length;
console.log(JSON.stringify({ passed, total: tests.length }));
