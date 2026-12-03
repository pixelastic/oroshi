import { formatWebhook } from '../formatWebhook.js';

describe('formatWebhook', () => {
  const input = {
    id: 1161299,
    name: 'project.synchronizeFiles(PROJECT_ID)',
    url: 'https://hook.eu2.make.com/4l7nd2vdh4o8elprkoa11cbagxg7ty6w',
    enabled: true,
    scenarioId: 2353107,
    teamId: 862420,
    typeName: 'gateway-webhook',
    data: { method: true, headers: false },
    udtId: 55,
  };

  it('keeps the listed fields only', () => {
    const actual = formatWebhook(input);

    expect(actual).toEqual({
      id: 1161299,
      name: 'project.synchronizeFiles(PROJECT_ID)',
      url: 'https://hook.eu2.make.com/4l7nd2vdh4o8elprkoa11cbagxg7ty6w',
      enabled: true,
      scenarioId: 2353107,
    });
  });
});
