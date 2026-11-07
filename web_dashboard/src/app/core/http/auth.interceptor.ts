import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { catchError, throwError } from 'rxjs';

import { TokenStorage } from '../auth/token-storage.service';

const errorReferences = new WeakMap<HttpErrorResponse, string>();

function randomHex(byteCount: number): string {
  const bytes = new Uint8Array(byteCount);
  globalThis.crypto.getRandomValues(bytes);
  return Array.from(bytes, (value) => value.toString(16).padStart(2, '0')).join('');
}

function bodyReference(error: HttpErrorResponse, key: 'trace_id' | 'request_id'): string | null {
  const body: unknown = error.error;
  if (typeof body !== 'object' || body === null || !(key in body)) return null;
  const value = (body as Record<string, unknown>)[key];
  return typeof value === 'string' && value.length > 0 ? value : null;
}

export function apiErrorReference(error: HttpErrorResponse): string | null {
  return (
    bodyReference(error, 'trace_id') ??
    error.headers.get('X-Trace-ID') ??
    bodyReference(error, 'request_id') ??
    error.headers.get('X-Request-ID') ??
    errorReferences.get(error) ??
    null
  );
}

export const authInterceptor: HttpInterceptorFn = (request, next) => {
  const token = inject(TokenStorage).token();
  const traceId = randomHex(16);
  const requestId = traceId;
  const spanId = randomHex(8);
  const setHeaders: Record<string, string> = {
    'X-Request-ID': requestId,
    traceparent: `00-${traceId}-${spanId}-01`,
  };
  if (token) setHeaders['Authorization'] = `Bearer ${token}`;

  const tracedRequest = request.clone({ setHeaders });
  return next(tracedRequest).pipe(
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse) {
        const reference =
          bodyReference(error, 'trace_id') ??
          error.headers.get('X-Trace-ID') ??
          bodyReference(error, 'request_id') ??
          error.headers.get('X-Request-ID') ??
          requestId;
        errorReferences.set(error, reference);
        const path = new URL(request.urlWithParams, globalThis.location.origin).pathname;
        console.error('api_request_failed', {
          method: request.method,
          path,
          status: error.status,
          requestId,
          traceId: reference,
        });
      }
      return throwError(() => error);
    }),
  );
};
