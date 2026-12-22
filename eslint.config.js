import config from 'aberlaas/configs/eslint';

export default [
  ...config,
  {
    name: 'oroshi/vendor',
    // Committed copies of third-party files, kept as published
    ignores: ['tools/ai/claude/config/mods/*/vendor/**'],
  },
  {
    name: 'oroshi/scripts-bin',
    files: ['scripts/bin/**'],
    rules: { 'n/hashbang': 'off' },
  },
  {
    name: 'oroshi/claude-mods',
    // A mod can only import files of its own folder, so not lodash
    files: ['tools/ai/claude/config/mods/**'],
    rules: {
      'aberlaas/prefer-lodash-methods': 'off',
      'aberlaas/prefer-lodash-chain': 'off',
      'aberlaas/prefer-lodash-is-empty': 'off',
    },
  },
  {
    name: 'oroshi/gnome-extension',
    files: ['tools/ubuntu/24.04/extensions/*/lib/**'],
    rules: {
      'import/no-unresolved': 'off',
      'import-x/no-unresolved': 'off',
      'aberlaas/prefer-lodash-methods': 'off',
      'aberlaas/prefer-lodash-chain': 'off',
      'aberlaas/prefer-lodash-is-empty': 'off',
    },
  },
];
