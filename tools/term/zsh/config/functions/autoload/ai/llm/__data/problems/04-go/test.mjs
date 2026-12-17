// Runs the Go tests of the problem in the sandbox, next to answer.go, and
// prints the result as the last line of stdout: {"passed":n,"total":n}
// The file runs alone in the sandbox, so it imports only Node built-ins
import { spawnSync } from 'node:child_process';
import { copyFileSync, writeFileSync } from 'node:fs';

// The Go files of the problem are not Go files in the repo: merge_test.go.txt
// needs answer.go to compile, and a go.mod there would break the Go tools of
// the repo. This file creates them in the sandbox
copyFileSync('merge_test.go.txt', 'merge_test.go');
writeFileSync('go.mod', 'module slots\n\ngo 1.21\n');

// Names of the test functions of merge_test.go
const TESTS = [
  'TestMergesOverlappingSlots',
  'TestMergesTouchingSlots',
  'TestKeepsSlotsWithAGapApart',
  'TestKeepsOverlappingLabelsApart',
  'TestKeepsTheLatestEndOfASlotInsideAnother',
  'TestMergesAChainOfSlotsGivenInAnyOrder',
  'TestSortsByStart',
  'TestSortsByLabelWhenStartsAreEqual',
  'TestDoesNotModifyItsInput',
  'TestReturnsNoSlotsForNoSlots',
];
// Go stops a test that never ends after GO_TIMEOUT, so the process timeout
// only guards against Go itself hanging
const GO_TIMEOUT = '20s';
const PROCESS_TIMEOUT_MS = 60000;

// A compile error prints no passed test, so it counts for zero. The vet checks
// are off, so a style warning does not fail a working answer
const { stdout } = spawnSync(
  'go',
  ['test', '-json', '-vet=off', '-timeout', GO_TIMEOUT, '.'],
  { encoding: 'utf8', timeout: PROCESS_TIMEOUT_MS },
);

const passedTests = new Set();
for (const line of (stdout ?? '').split('\n')) {
  try {
    const { Action, Test } = JSON.parse(line);
    if (Action === 'pass' && TESTS.includes(Test)) {
      passedTests.add(Test);
    }
  } catch {
    // Go prints some lines that are not JSON, they hold no result
  }
}
console.log(JSON.stringify({ passed: passedTests.size, total: TESTS.length }));
