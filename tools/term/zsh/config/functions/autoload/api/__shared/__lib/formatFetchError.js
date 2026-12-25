import { _ } from 'golgoth';

export let __;

// The user info of a URL: proxy URLs hold a token there
const CREDENTIALS = /\/\/[^/\s]*@/g;

/**
 * Format the failure of a network request, with the cause that fetch hides.
 * Credentials in URLs are masked
 * @param {Error} error - Error thrown by fetch, or by a library that wraps it
 * @returns {string} The message, followed by the code and the message of its deepest cause
 */
export function formatFetchError(error) {
  const cause = __.rootCause(error);
  const detail =
    cause === error
      ? ''
      : _.chain([cause.code, cause.message]).compact().join(' ').value();
  const message = detail ? `${error.message} (${detail})` : error.message;

  return message.replace(CREDENTIALS, '//***@');
}

__ = {
  /**
   * Follow the chain of causes of an error
   * @param {Error} error - Error to start from
   * @returns {Error} The deepest cause, or the error itself without any cause
   */
  rootCause(error) {
    return error.cause ? __.rootCause(error.cause) : error;
  },
};
