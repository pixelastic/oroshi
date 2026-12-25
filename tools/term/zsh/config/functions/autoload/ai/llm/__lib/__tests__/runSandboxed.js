import { chmod } from 'node:fs/promises';
import net from 'node:net';
import { fileURLToPath } from 'node:url';
import { exists, remove, tmpDirectory, write } from 'firost';
import { runSandboxed } from '../runSandboxed.js';

describe('runSandboxed', () => {
  const timeoutMs = 60000;
  const outsideFile = fileURLToPath(import.meta.url);

  describe('execution', () => {
    const success = { stderr: '', exitCode: 0, timedOut: false };
    it.each([
      {
        title: 'a node program',
        runtime: 'node main.js',
        files: { 'main.js': 'console.log("from node");' },
        expected: { ...success, stdout: 'from node\n' },
      },
      {
        title: 'a zsh program',
        runtime: 'zsh main.zsh',
        files: { 'main.zsh': 'print "from zsh"' },
        expected: { ...success, stdout: 'from zsh\n' },
      },
      {
        title: 'a go program',
        runtime: 'go run .',
        files: {
          'go.mod': 'module sandbox\n\ngo 1.22\n',
          'main.go': dedent`
            package main

            import "fmt"

            func main() { fmt.Println("from go") }
          `,
        },
        expected: { ...success, stdout: 'from go\n' },
      },
      {
        title: 'a failing program',
        runtime: 'node main.js',
        files: {
          'main.js':
            'console.log("out"); console.error("err"); process.exit(3);',
        },
        expected: {
          stdout: 'out\n',
          stderr: 'err\n',
          exitCode: 3,
          timedOut: false,
        },
      },
    ])('runs $title', async ({ runtime, files, expected }) => {
      const actual = await runSandboxed({ runtime, files, timeoutMs });

      expect(actual).toEqual(expected);
    });

    // `yarn run` puts such a wrapper of node first in the PATH
    it('runs a program started by a wrapper script in /tmp', async () => {
      const directory = tmpDirectory('llm-wrapper', { forceDisk: true });
      await write(
        `#!/bin/sh\nexec "${process.execPath}" "$@"\n`,
        `${directory}/node`,
      );
      await chmod(`${directory}/node`, 0o755);
      vi.stubEnv('PATH', `${directory}:${process.env.PATH}`);

      let actual;
      try {
        actual = await runSandboxed({
          runtime: 'node main.js',
          files: { 'main.js': 'console.log("wrapped");' },
          timeoutMs,
        });
      } finally {
        vi.unstubAllEnvs();
        await remove(directory);
      }

      expect(actual).toHaveProperty('stdout', 'wrapped\n');
    });

    it('kills a program that never ends, and sets timedOut', async () => {
      const startedAt = Date.now();
      const actual = await runSandboxed({
        runtime: 'node main.js',
        files: { 'main.js': 'setInterval(() => {}, 1000);' },
        timeoutMs: 1000,
      });

      expect(actual).toHaveProperty('timedOut', true);
      expect(Date.now() - startedAt).toBeLessThan(10000);
    });

    it('removes the temp directory after the run', async () => {
      const { stdout } = await runSandboxed({
        runtime: 'node main.js',
        files: { 'main.js': 'console.log(process.cwd());' },
        timeoutMs,
      });

      const actual = await exists(stdout.trim());

      expect(actual).toEqual(false);
    });
  });

  describe('isolation', () => {
    it.each([
      {
        title: 'cannot read a file outside the temp directory',
        files: {
          'main.mjs': dedent`
            import fs from 'node:fs';
            try {
              fs.readFileSync(${JSON.stringify(outsideFile)});
              console.log('read');
            } catch (error) {
              console.log(error.code);
            }
          `,
        },
        expected: 'EACCES\n',
      },
      {
        title: 'can write inside the temp directory',
        files: {
          'main.mjs': dedent`
            import fs from 'node:fs';
            fs.writeFileSync('out.txt', 'written');
            console.log(fs.readFileSync('out.txt', 'utf8'));
          `,
        },
        expected: 'written\n',
      },
    ])('$title', async ({ files, expected }) => {
      const actual = await runSandboxed({
        runtime: 'node main.mjs',
        files,
        timeoutMs,
      });

      expect(actual).toHaveProperty('stdout', expected);
    });

    it('cannot open a network connection', async () => {
      const server = net.createServer((socket) => socket.end());
      // Agent sandboxes refuse port 0, but allow the 40000-40999 range
      const port = 40000 + (process.pid % 1000);
      await new Promise((resolve) => server.listen(port, '127.0.0.1', resolve));

      let actual;
      try {
        actual = await runSandboxed({
          runtime: 'node main.mjs',
          files: {
            'main.mjs': dedent`
              import net from 'node:net';
              const socket = net.connect(${port}, '127.0.0.1');
              socket.on('connect', () => {
                console.log('connected');
                process.exit(0);
              });
              socket.on('error', (error) => {
                console.log(error.code);
                process.exit(0);
              });
            `,
          },
          timeoutMs,
        });
      } finally {
        server.close();
      }

      expect(actual).toHaveProperty('stdout', 'EPERM\n');
    });
  });
});
