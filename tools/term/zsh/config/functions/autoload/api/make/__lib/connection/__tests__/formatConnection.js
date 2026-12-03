import { formatConnection } from '../formatConnection.js';

describe('formatConnection', () => {
  const input = {
    id: 3416729,
    name: 'My Airtable connection',
    accountName: 'airtable2',
    accountLabel: 'Airtable',
    accountType: 'oauth',
    expire: '2027-01-01T00:00:00.000Z',
    theme: '#fccd48',
    metadata: { type: 'email', value: 'someone@example.com' },
    uid: 'usrABC',
    scenarioUsages: [
      { id: 11, name: 'Sync' },
      { id: 12, name: 'Backup' },
    ],
    teamId: 862420,
    scopesCnt: 3,
    scoped: true,
    editable: true,
    upgradeable: false,
    visibility: 'team',
    authorId: 5,
    hookUsages: [{ id: 1 }],
    connectedSystemId: null,
    packageName: null,
    token: 'should-never-leak',
    newUnknownField: 'nope',
  };

  it('keeps the listed fields, and groups the provider fields under metadata', () => {
    const actual = formatConnection(input);

    expect(actual).toEqual({
      id: 3416729,
      name: 'My Airtable connection',
      accountName: 'airtable2',
      accountLabel: 'Airtable',
      accountType: 'oauth',
      expire: '2027-01-01T00:00:00.000Z',
      theme: '#fccd48',
      scenarioIds: [11, 12],
      metadata: { type: 'email', value: 'someone@example.com', uid: 'usrABC' },
    });
  });

  it('drops every other field, including an unknown one', () => {
    const actual = formatConnection(input);

    expect(actual).not.toHaveProperty('token');
    expect(actual).not.toHaveProperty('newUnknownField');
    expect(actual).not.toHaveProperty('teamId');
    expect(actual).not.toHaveProperty('scenarioUsages');
  });

  it('lists the Scenario IDs, empty when no Scenario uses it', () => {
    const actual = formatConnection({ ...input, scenarioUsages: [] });

    expect(actual).toHaveProperty('scenarioIds', []);
  });
});
