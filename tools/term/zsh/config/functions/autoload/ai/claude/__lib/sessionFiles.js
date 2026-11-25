import { createReadStream } from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import readline from 'node:readline';
import { _ } from 'golgoth';

/**
 * Find the folder holding the project folders
 * @param {object} [options] - Options
 * @param {string} [options.projectsDirectory] - Overrides the default folder
 * @returns {string} $CLAUDE_PROJECTS_DIR, or ~/.claude/projects by default
 */
export function projectsDirectory(options = {}) {
  return (
    options.projectsDirectory ||
    process.env.CLAUDE_PROJECTS_DIR ||
    path.join(os.homedir(), '.claude', 'projects')
  );
}

/**
 * Keep the sessions, leaving the sub-agent files out
 * @param {string[]} files - Absolute paths of session files
 * @returns {string[]} The files that are not sub-agent files
 */
export function withoutSubagents(files) {
  return _.reject(files, (file) => _.includes(file, '/subagents/'));
}

/**
 * Count the sessions a lister finds
 * @param {Function} listFiles - Returns the session files, or throws
 * @returns {Promise<number>} Number of sessions, zero when listing fails
 */
export async function countSessions(listFiles) {
  try {
    return withoutSubagents(await listFiles()).length;
  } catch {
    return 0;
  }
}

/**
 * Read a file line by line
 * @param {string} file - Absolute path to a file
 * @returns {AsyncIterable<string>} The lines of the file
 */
export function readLines(file) {
  return readline.createInterface({
    input: createReadStream(file),
    crlfDelay: Infinity,
  });
}

/**
 * Parse a JSON line, ignoring the broken ones
 * @param {string} raw - A JSONL line
 * @returns {object|null} The parsed line, or null when it is broken
 */
export function parseLine(raw) {
  try {
    return JSON.parse(raw);
  } catch {
    return null;
  }
}
