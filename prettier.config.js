import config from 'aberlaas/configs/prettier';
import { xmlPlugin } from './tools/_languages/xml/prettier.config.js';

export default {
  ...config,
  plugins: [...config.plugins, xmlPlugin],
  overrides: [
    ...(config.overrides ?? []),
    // Committed copies of third-party files have no pragma, so they stay as
    // published. An ignore file would not work, as prettier-fix disables ignore files
    {
      files: 'tools/ai/claude/config/mods/*/vendor/**',
      options: { requirePragma: true },
    },
  ],
};
