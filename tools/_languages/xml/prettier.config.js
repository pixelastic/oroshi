import { fileURLToPath } from 'node:url';

// Load plugins through their absolute path, so they work from any directory
export default fileURLToPath(import.meta.resolve('@prettier/plugin-xml'));
