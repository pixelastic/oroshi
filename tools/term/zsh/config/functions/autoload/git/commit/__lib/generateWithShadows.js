import { _, pMap } from 'golgoth';
import { run } from 'firost';

export let __;

// Sonnet is the source of the real message, the others are telemetry.
// Changing a Model is a one-line edit of this constant
export const MODELS = [
  { name: 'sonnet', modelId: 'anthropic/claude-sonnet-5-5' },
  { name: 'small', modelId: 'enablers/small' },
  { name: 'medium', modelId: 'enablers/medium' },
  { name: 'haiku', modelId: 'anthropic/claude-haiku-5-5' },
];

// A shadow still running after this delay is stopped and recorded as timeout
export const SHADOW_TIMEOUT_MS = 60000;

/**
 * Ask every Model for a commit message, in parallel, from the same text file
 * @param {string} textFile - Path to the file holding the prompt and the diff
 * @returns {Promise<object[]>} Per Model: name, modelId, status, durationMs, output. Sonnet also holds its error when it failed
 */
export async function generateWithShadows(textFile) {
  return await pMap(MODELS, (model) => __.generate(model, textFile), {
    concurrency: _.size(MODELS),
  });
}

__ = {
  /**
   * Run one Model and time the call
   * @param {object} model - Entry of MODELS
   * @param {string} textFile - Path to the file holding the prompt and the diff
   * @returns {Promise<object>} Name, modelId, status, durationMs and output
   */
  async generate(model, textFile) {
    const start = Date.now();
    const command = [
      'bin-zsh',
      'enablers-model-prompt',
      '--modelId',
      model.modelId,
      '--text-file',
      textFile,
    ];

    // Sonnet is the real message: no timeout. Its failure is returned with the
    // error, so the record can be written before the commit is blocked
    if (model.name === 'sonnet') {
      try {
        const result = await __.run(command, { stdout: false });
        return __.toResult(model, start, 'ok', result.stdout);
      } catch (error) {
        return { ...__.toResult(model, start, 'error', ''), error };
      }
    }

    // Shadows are telemetry: a failure or a timeout is recorded, never thrown
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), SHADOW_TIMEOUT_MS);
    try {
      const result = await __.run(command, {
        stdout: false,
        cancelSignal: controller.signal,
      });
      return __.toResult(model, start, 'ok', result.stdout);
    } catch (_err) {
      const status = controller.signal.aborted ? 'timeout' : 'error';
      return __.toResult(model, start, status, '');
    } finally {
      clearTimeout(timer);
    }
  },
  /**
   * Build the result of one Model call, timed from its start
   * @param {object} model - Entry of MODELS
   * @param {number} start - Timestamp of the start of the call
   * @param {string} status - ok, error or timeout
   * @param {string} output - Raw output of the Model, empty on failure
   * @returns {object} Name, modelId, status, durationMs and output
   */
  toResult(model, start, status, output) {
    return { ...model, status, durationMs: Date.now() - start, output };
  },
  run,
};
