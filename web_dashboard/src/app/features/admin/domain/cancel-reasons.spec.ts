import { cancelReasonLabel } from './cancel-reasons';

describe('cancelReasonLabel', () => {
  it('names a known reason and shows an unknown one as it is', () => {
    expect(cancelReasonLabel('expired')).toBe('Not paid in time');
    expect(cancelReasonLabel('something_new')).toBe('something_new');
  });
});
