import { EventEmitter } from 'node:events';
import { __, promptModel } from '../promptModel.js';

describe('promptModel', () => {
  const path = 'groq/test-model';
  let child;
  const run = () => promptModel({ path, prompt: 'hi', timeoutMs: 1000 });
  const finish = ({ stdout = '', stderr = '', exitCode = 0 }) => {
    child.stdout.emit('data', stdout);
    child.stderr.emit('data', stderr);
    child.emit('close', exitCode);
  };

  beforeEach(() => {
    vi.useFakeTimers();
    child = Object.assign(new EventEmitter(), {
      pid: 4242,
      stdout: new EventEmitter(),
      stderr: new EventEmitter(),
      stdin: Object.assign(new EventEmitter(), { end: vi.fn() }),
    });
    vi.spyOn(__, 'spawn').mockReturnValue(child);
    vi.spyOn(process, 'kill').mockReturnValue(true);
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  it('calls llm-prompt with the Model, as JSON with stats, and sends the prompt on stdin', async () => {
    const promise = run();
    finish({ stdout: JSON.stringify({ response: 'ok', stats: { cost: 1 } }) });
    await promise;

    const [command, args] = __.spawn.mock.calls[0];
    expect(command).toEqual('zsh');
    expect(args).toEqual(
      expect.arrayContaining(['--model', path, '--json', '--stats']),
    );
    expect(child.stdin.end).toHaveBeenCalledWith('hi');
  });

  it('returns the answer and the stats', async () => {
    const promise = run();
    finish({ stdout: JSON.stringify({ response: 'ok', stats: { cost: 1 } }) });

    const actual = await promise;

    expect(actual).toEqual({
      answer: 'ok',
      stats: { cost: 1 },
      timedOut: false,
      truncated: false,
    });
  });

  it('returns truncated true when llm-prompt prints the flag', async () => {
    const promise = run();
    finish({
      stdout: JSON.stringify({
        response: '',
        stats: { cost: 1 },
        truncated: true,
      }),
    });

    const actual = await promise;

    expect(actual).toEqual({
      answer: '',
      stats: { cost: 1 },
      timedOut: false,
      truncated: true,
    });
  });

  it('kills the process group and returns an empty answer on timeout', async () => {
    const promise = run();
    vi.advanceTimersByTime(1000);
    finish({ exitCode: null });

    const actual = await promise;

    expect(process.kill).toHaveBeenCalledWith(-4242, 'SIGKILL');
    expect(actual).toEqual({
      answer: '',
      stats: null,
      timedOut: true,
      truncated: false,
    });
  });

  it('rejects with stderr when the command fails', async () => {
    const promise = run();
    finish({ stderr: 'Rate limit reached\n', exitCode: 1 });

    let actual = null;
    try {
      await promise;
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('message', 'Rate limit reached');
  });

  it('rejects when the command prints no JSON', async () => {
    const promise = run();
    finish({ stdout: 'not json' });

    let actual = null;
    try {
      await promise;
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty(
      'message',
      'llm-prompt printed no JSON: not json',
    );
  });
});
