import { firostError } from 'firost';
import { __, runRerun } from '../runRerun.js';

describe('runRerun', () => {
  beforeEach(() => {
    vi.spyOn(__, 'callApi').mockReturnValue({ workflow_id: 'runB' });
    vi.spyOn(__, 'runRead').mockReturnValue({ id: 'runB', jobs: [] });
  });

  it('sends a POST to the rerun endpoint of the run', async () => {
    await runRerun({ runId: 'runA' });

    expect(__.callApi).toHaveBeenCalledWith('workflow/runA/rerun', {
      method: 'POST',
      body: {},
    });
  });

  it('returns the new run, read like run-read', async () => {
    const actual = await runRerun({ runId: 'runA' });

    expect(__.runRead).toHaveBeenCalledWith({ runId: 'runB' });
    expect(actual).toEqual({ id: 'runB', jobs: [] });
  });

  it.each([
    { title: 'empty', input: '' },
    { title: 'missing', input: undefined },
  ])('throws when the id is $title', async ({ input }) => {
    let actual = null;
    try {
      await runRerun({ runId: input });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'CIRCLECI_MISSING_ARGUMENT');
    expect(actual).toHaveProperty('message', 'Pass the id of the run');
    expect(__.callApi).not.toHaveBeenCalled();
  });

  it('lets a failed call through as a request error', async () => {
    __.callApi.mockImplementation(() => {
      throw firostError('CIRCLECI_REQUEST_FAILED', '404 Not found');
    });

    let actual = null;
    try {
      await runRerun({ runId: 'runA' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'CIRCLECI_REQUEST_FAILED');
    expect(__.runRead).not.toHaveBeenCalled();
  });

  describe('when CircleCI has not indexed the new run yet', () => {
    const notFound = () =>
      firostError(
        'CIRCLECI_REQUEST_FAILED',
        '404 {"message":"Workflow not found."}',
      );

    beforeEach(() => {
      vi.spyOn(__, 'sleep').mockReturnValue();
    });

    it('waits and reads again until the new run is available', async () => {
      __.runRead
        .mockImplementationOnce(() => {
          throw notFound();
        })
        .mockImplementationOnce(() => {
          throw notFound();
        })
        .mockReturnValue({ id: 'runB', jobs: [] });

      const actual = await runRerun({ runId: 'runA' });

      expect(actual).toEqual({ id: 'runB', jobs: [] });
      expect(__.runRead).toHaveBeenCalledTimes(3);
      expect(__.sleep).toHaveBeenCalledTimes(2);
      expect(__.callApi).toHaveBeenCalledTimes(1);
    });

    it('gives up with the 404 when the run never shows up', async () => {
      __.runRead.mockImplementation(() => {
        throw notFound();
      });

      let actual = null;
      try {
        await runRerun({ runId: 'runA' });
      } catch (error) {
        actual = error;
      }

      expect(actual).toHaveProperty('code', 'CIRCLECI_REQUEST_FAILED');
      expect(actual.message).toContain('404');
      expect(__.runRead).toHaveBeenCalledTimes(10);
      expect(__.callApi).toHaveBeenCalledTimes(1);
    });

    it('does not retry on another error', async () => {
      __.runRead.mockImplementation(() => {
        throw firostError('CIRCLECI_REQUEST_FAILED', '500 Server error');
      });

      let actual = null;
      try {
        await runRerun({ runId: 'runA' });
      } catch (error) {
        actual = error;
      }

      expect(actual.message).toContain('500');
      expect(__.runRead).toHaveBeenCalledTimes(1);
      expect(__.sleep).not.toHaveBeenCalled();
    });
  });
});
