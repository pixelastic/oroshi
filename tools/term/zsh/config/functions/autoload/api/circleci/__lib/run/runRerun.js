import { firostError, sleep } from 'firost';
import { callApi } from '../callApi.js';
import { runRead } from './runRead.js';

export let __;

// CircleCI creates the new Run asynchronously, and the read endpoint answers
// 404 for a few seconds
const READ_MAX_ATTEMPTS = 10;
const READ_DELAY_IN_MS = 1000;

/**
 * Rerun every Job of one Run of CircleCI
 * @param {object} options - Id of the Run
 * @param {string} options.runId - Id of the Run (a workflow UUID)
 * @returns {Promise<object>} The new Run, formatted
 */
export async function runRerun(options) {
  const { runId } = options;

  if (!runId) {
    throw firostError('CIRCLECI_MISSING_ARGUMENT', 'Pass the id of the run');
  }

  // An empty body keeps the default of CircleCI: rerun every job
  const response = await __.callApi(`workflow/${runId}/rerun`, {
    method: 'POST',
    body: {},
  });

  // CircleCI starts a new workflow, which is the run to print
  return await __.readWhenAvailable(response.workflow_id);
}

__ = {
  /**
   * Read a Run, waiting for CircleCI to make a new Run available
   * @param {string} runId - Id of the Run
   * @returns {Promise<object>} The Run, formatted
   */
  async readWhenAvailable(runId) {
    let attempt = 1;
    while (true) {
      try {
        return await __.runRead({ runId });
      } catch (error) {
        const isNotFound = `${error.message}`.startsWith('404');
        if (!isNotFound || attempt >= READ_MAX_ATTEMPTS) {
          throw error;
        }
      }
      attempt += 1;
      await __.sleep(READ_DELAY_IN_MS);
    }
  },
  callApi,
  runRead,
  sleep,
};
