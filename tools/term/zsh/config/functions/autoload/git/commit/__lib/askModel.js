import { read, run } from 'firost';

export let __;

// Changing the Model is a one-line edit of this constant
export const MODEL_ID = 'anthropic/medium';

/**
 * Ask the Model for a commit message, from a text file
 * @param {string} textFile - Path to the file holding the prompt and the diff
 * @returns {Promise<string>} Raw output of the Model
 */
export async function askModel(textFile) {
  const input = await __.read(textFile);
  const result = await __.run(['bin-zsh', 'llm-prompt', '--model', MODEL_ID], {
    stdout: false,
    input,
  });
  return result.stdout;
}

__ = {
  read,
  run,
};
