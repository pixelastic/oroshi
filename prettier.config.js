import { fileURLToPath } from 'node:url';
import config from 'aberlaas/configs/prettier';

// Load plugins through their absolute path, so they work from any directory
const xmlPlugin = fileURLToPath(import.meta.resolve('@prettier/plugin-xml'));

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
