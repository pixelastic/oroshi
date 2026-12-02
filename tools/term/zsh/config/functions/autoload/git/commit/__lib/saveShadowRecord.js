import path from 'node:path';
import { _, dayjs } from 'golgoth';
import { absolute, env, mkdirp, write } from 'firost';

export let __;

/**
 * Save one record folder for a run: the input, and one file per Model
 * @param {object} options - Options
 * @param {string} options.input - Exact prompt and diff sent to the Models
 * @param {object[]} options.results - Results of generateWithShadows
 * @param {string} options.repoRoot - Root of the repo, its basename names the record
 */
export async function saveShadowRecord({ input, results, repoRoot }) {
  const timestamp = dayjs().format('YYYY-MM-DDTHHmmss');
  const folder = absolute(
    env('OROSHI_FOLDER_STATE'),
    'commit-shadow',
    `${timestamp}-${path.basename(repoRoot)}`,
  );
  await mkdirp(folder);

  await write(input, `${folder}/input.md`);
  await Promise.all(
    _.map(results, (result) =>
      write(__.toModelFile(result), `${folder}/${result.name}.md`),
    ),
  );
}

__ = {
  /**
   * @param {object} result - Result of one Model
   * @returns {string} YAML frontmatter followed by the raw output
   */
  toModelFile(result) {
    return [
      '---',
      `model: ${result.modelId}`,
      `status: ${result.status}`,
      `duration_ms: ${result.durationMs}`,
      '---',
      result.output,
    ].join('\n');
  },
};
