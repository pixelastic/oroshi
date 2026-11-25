import { _ } from 'golgoth';
import { summarizeUsage } from './summarizeUsage.js';

const sessionId = process.argv[2];
const summary = await summarizeUsage({ sessionId });

const fmt = (n) => n.toLocaleString('en-US');
const { totals } = summary;
const scope = sessionId ? `session ${sessionId}` : 'all sessions';

console.log(`SCOPE: ${scope}`);
console.log(
  `${fmt(summary.fileCount)} files, ${fmt(summary.messageCount)} unique messages\n`,
);

console.log('TOTALS (tokens)');
_.each(totals, (value, type) => {
  console.log(`  ${_.padEnd(type, 11)} ${_.padStart(fmt(value), 15)}`);
});

console.log('\nTOP 10 PROJECTS (by output + cacheWrite)');
_.chain(summary.projects)
  .take(10)
  .each((row) => {
    console.log(
      `  ${_.chain(row.project).truncate({ length: 48 }).padEnd(49).value()}` +
        `out ${_.padStart(fmt(row.output), 11)}  write ${_.padStart(fmt(row.cacheWrite), 12)}`,
    );
  })
  .value();

console.log('\nTOOLS (result size, ~4 chars per token)');
_.chain(summary.tools)
  .take(12)
  .each((row) => {
    console.log(
      `  ${_.chain(row.name).truncate({ length: 38 }).padEnd(39).value()}` +
        `${_.padStart(fmt(row.calls), 8)} calls  ~${_.padStart(fmt(Math.round(row.chars / 4)), 12)} tokens`,
    );
  })
  .value();
