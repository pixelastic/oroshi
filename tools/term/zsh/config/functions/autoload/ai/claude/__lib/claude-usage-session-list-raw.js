import { _, dayjs } from 'golgoth';
import { listProjects } from './listProjects.js';
import { listSessions } from './listSessions.js';
import { listWorktrees } from './listWorktrees.js';

const [level, argument] = process.argv.slice(2);

/**
 * Remove the separator from a field, so it cannot break the ▮-separated fields
 * @param {string} text - Text of a field
 * @returns {string} The text, without separator
 */
function field(text) {
  return text.replaceAll('▮', ' ');
}

/**
 * Build the lines of the sessions of a Worktree
 * @param {string} worktreePath - Path of the Worktree
 * @returns {Promise<string[]>} Lines, as id▮title▮date
 */
async function sessionLines(worktreePath) {
  const sessions = await listSessions(worktreePath);
  const lines = _.map(sessions, ({ uuid, title, timestamp }) => {
    const date = dayjs(timestamp).format('YYYY-MM-DD HH:mm');
    return `${uuid}▮${field(title)}▮${date}`;
  });
  return ['all▮All sessions▮', ...lines];
}

/**
 * Build the lines of the Worktrees of a project
 * @param {string} mainPath - Path of the Git Repo Main
 * @returns {Promise<string[]>} Lines, as path▮name▮session count
 */
async function worktreeLines(mainPath) {
  const worktrees = await listWorktrees(mainPath);
  const lines = _.map(
    worktrees,
    ({ path, name, sessionCount }) => `${path}▮${field(name)}▮${sessionCount}`,
  );
  return ['all▮Whole project▮', ...lines];
}

/**
 * Build the lines of the projects that have sessions
 * @param {string} registry - Registered projects, one name▮path per line
 * @returns {Promise<string[]>} Lines, as name▮name▮session count
 */
async function projectLines(registry) {
  const registered = _.chain(registry)
    .split('\n')
    .compact()
    .map((line) => _.zipObject(['name', 'path'], line.split('▮')))
    .value();
  const projects = await listProjects(registered);
  return _.map(
    projects,
    ({ name, sessionCount }) => `${field(name)}▮${field(name)}▮${sessionCount}`,
  );
}

try {
  const builders = {
    sessions: sessionLines,
    worktrees: worktreeLines,
    projects: projectLines,
  };
  console.log((await builders[level](argument)).join('\n'));
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
