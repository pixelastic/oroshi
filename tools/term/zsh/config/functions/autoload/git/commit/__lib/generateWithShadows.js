import { _, pMap } from 'golgoth';
import { run } from 'firost';

export let __;

// Sonnet is the source of the real message, the others are telemetry.
// Changing a Model is a one-line edit of this constant
export const MODELS = [
  { name: 'sonnet', modelId: 'anthropic/claude-sonnet-5-5' },
  { name: 'small', modelId: 'enablers/small' },
  { name: 'medium', modelId: 'enablers/medium' },
];

/**
 * Ask every Model for a commit message, in parallel, from the same text file
 * @param {string} textFile - Path to the file holding the prompt and the diff
 * @returns {Promise<object[]>} Per Model: name, modelId, status, durationMs, output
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
    const result = await __.run(
      [
        'bin-zsh',
        'enablers-model-prompt',
        '--modelId',
        model.modelId,
        '--text-file',
        textFile,
      ],
      { stdout: false },
    );

    return {
      ...model,
      status: 'ok',
      durationMs: Date.now() - start,
      output: result.stdout,
    };
  },
  run,
};
