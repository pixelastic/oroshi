/**
 * Split the full path of a Model into its Provider and its name
 * Model names can contain slashes, only the first one splits
 * @param {string} path - Full path of the Model, like together/openai/gpt-oss-120b
 * @returns {{providerName: string, model: string}} The Provider and the Model name
 */
export function parseModelPath(path) {
  const [providerName, ...rest] = path.split('/');
  return { providerName, model: rest.join('/') };
}
