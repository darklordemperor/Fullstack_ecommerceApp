import { REPORT_REASONS, reasonSummary, reportReasonLabel, topReason } from './content-reports';

describe('content report domain', () => {
  it('labels every reason the API accepts', () => {
    expect(REPORT_REASONS.map((reason) => reason.value)).toEqual([
      'spam',
      'offensive',
      'off_topic',
      'personal_info',
      'other',
    ]);
    expect(reportReasonLabel('personal_info')).toBe('Personal information');
    expect(reportReasonLabel('unknown')).toBe('unknown');
  });

  it('summarises reasons most reported first', () => {
    expect(reasonSummary({ spam: 1, personal_info: 2, offensive: 0 })).toBe(
      '2 × Personal information · 1 × Spam',
    );
    expect(reasonSummary({ spam: 1, off_topic: 1 })).toBe('1 × Off-topic · 1 × Spam');
    expect(reasonSummary({})).toBe('');
  });

  it('defaults the removal reason to the top reported one', () => {
    expect(topReason({ spam: 1, offensive: 3 })).toBe('offensive');
    expect(topReason({ spam: 2, offensive: 2 })).toBe('spam'); // display order breaks ties
    expect(topReason({})).toBe('other');
  });
});
