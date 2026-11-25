import { _, dayjs } from 'golgoth';
import { listSessions } from './listSessions.js';

const [worktreePath] = process.argv.slice(2);

try {
  const sessions = await listSessions(worktreePath);
  const lines = _.map(sessions, ({ uuid, title, timestamp }) => {
    const date = dayjs(timestamp).format('YYYY-MM-DD HH:mm');
    // The title must not break the ▮-separated fields
    return `${uuid}▮${title.replaceAll('▮', ' ')}▮${date}`;
  });
  console.log(['all▮All sessions▮', ...lines].join('\n'));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
