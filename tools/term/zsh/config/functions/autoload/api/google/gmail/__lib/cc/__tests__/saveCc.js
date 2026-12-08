import { __, saveCc } from '../saveCc.js';

describe('saveCc', () => {
  const existing = [
    {
      filename: 'report.pdf',
      contentType: 'application/pdf',
      content: Buffer.from('PDF'),
    },
  ];
  const draft = {
    draftId: 'd1',
    threadId: 't1',
    from: 'me@example.com',
    to: 'you@example.com',
    cc: 'carol@example.com',
    subject: 'Hello',
    inReplyTo: '<m2@example.com>',
    references: '<m1@example.com> <m2@example.com>',
    text: 'hi there',
    html: '<p>hi there</p>',
    attachments: existing,
  };

  beforeEach(() => {
    vi.spyOn(__, 'loadDraft').mockReturnValue(draft);
    vi.spyOn(__, 'buildRaw').mockReturnValue(Buffer.from('MIME'));
    vi.spyOn(__, 'saveDraft').mockReturnValue({
      id: 'd1',
      message: { id: 'm2', threadId: 't1' },
    });
  });

  it('rebuilds the Draft with the new Cc and keeps everything else', async () => {
    const update = vi.fn().mockReturnValue('dave@example.com');

    await saveCc({ draftId: 'd1', update });

    expect(update).toHaveBeenCalledWith('carol@example.com');
    expect(__.buildRaw).toHaveBeenCalledWith({
      from: 'me@example.com',
      to: 'you@example.com',
      cc: 'dave@example.com',
      subject: 'Hello',
      body: 'hi there',
      html: '<p>hi there</p>',
      inReplyTo: '<m2@example.com>',
      references: '<m1@example.com> <m2@example.com>',
      attachments: existing,
    });
  });

  it('saves the MIME in the Thread of the Draft', async () => {
    await saveCc({ draftId: 'd1', update: () => '' });

    expect(__.saveDraft).toHaveBeenCalledWith({
      draftId: 'd1',
      threadId: 't1',
      mime: Buffer.from('MIME'),
    });
  });

  it('returns the ids, the url and the Cc', async () => {
    const actual = await saveCc({ draftId: 'd1', update: () => 'a@b.c' });

    expect(actual).toEqual({
      draftId: 'd1',
      threadId: 't1',
      url: 'https://mail.google.com/mail/u/0/#drafts?compose=m2',
      cc: 'a@b.c',
    });
  });

  it('fails with GMAIL_DRAFT_ID_MISSING and loads nothing without a draftId', async () => {
    let actual = null;
    try {
      await saveCc({ update: () => '' });
    } catch (error) {
      actual = error;
    }

    expect(actual).toHaveProperty('code', 'GMAIL_DRAFT_ID_MISSING');
    expect(__.loadDraft).not.toHaveBeenCalled();
  });
});
