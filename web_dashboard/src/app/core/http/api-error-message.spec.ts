import { HttpErrorResponse } from '@angular/common/http';

import { apiErrorMessage } from './api-error-message';

describe('apiErrorMessage', () => {
  it('describes network failures', () => {
    expect(apiErrorMessage(new HttpErrorResponse({ status: 0 }), 'Fallback')).toContain(
      'Cannot connect to backend',
    );
  });

  it('uses structured backend errors', () => {
    const error = new HttpErrorResponse({
      status: 400,
      error: { error: 'Invalid request' },
    });
    expect(apiErrorMessage(error, 'Fallback')).toBe('Invalid request');
  });

  it('falls back for unknown response bodies', () => {
    const error = new HttpErrorResponse({ status: 500, error: 'broken' });
    expect(apiErrorMessage(error, 'Try again')).toBe('Try again');
  });
});
