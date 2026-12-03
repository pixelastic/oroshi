import { callApi } from '../callApi.js';

export let __;

/**
 * Tell if one Connection still works, by testing it against its service
 * @param {object} options - ID of the Connection
 * @param {number|string} options.id - Connection ID
 * @returns {Promise<boolean>} True when the service accepts the Connection
 */
export async function connectionVerify(options) {
  const { id } = options;

  const response = await __.callApi(`connections/${id}/test`, {
    method: 'POST',
  });
  return response.verified;
}

__ = {
  callApi,
};
