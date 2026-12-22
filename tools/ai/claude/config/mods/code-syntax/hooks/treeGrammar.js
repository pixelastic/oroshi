// Box drawing characters linking the entries of a tree
const BRANCH = '│├└─';
// Character of an entry name: not a space, a # or a branch
const NAME = `[^\\s#${BRANCH}]`;

/**
 * Describe the output of `tree` as a highlight.js language
 * @returns {object} Language definition
 */
export function treeGrammar() {
  return {
    name: 'Tree',
    contains: [
      { scope: 'comment', begin: /#/, end: /$/ },
      { scope: 'branch', begin: new RegExp(`[${BRANCH}]+`) },
      { scope: 'dir', begin: new RegExp(`${NAME}+\\/(?=\\s|$)`) },
      { scope: 'file', begin: new RegExp(`${NAME}+`) },
    ],
  };
}
