import { HttpErrorResponse } from '@angular/common/http';

import { apiErrorReference } from './auth.interceptor';

export function apiErrorMessage(error: HttpErrorResponse, fallback: string): string {
  const reference = apiErrorReference(error);
  const withReference = (message: string): string =>
    reference ? `${message} Reference: ${reference}` : message;
  if (error.status === 0) {
    return withReference('Cannot connect to backend. Check Docker and port 8080.');
  }
  const body: unknown = error.error;
  if (typeof body === 'object' && body !== null && 'error' in body) {
    const apiError = (body as Record<string, unknown>)['error'];
    if (typeof apiError === 'string') return withReference(apiError);
  }
  return withReference(fallback);
}
