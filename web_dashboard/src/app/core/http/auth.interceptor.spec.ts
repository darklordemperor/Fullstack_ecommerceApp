import {
  HttpClient,
  HttpErrorResponse,
  provideHttpClient,
  withInterceptors,
} from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { apiErrorReference, authInterceptor } from './auth.interceptor';

describe('authInterceptor traceability', () => {
  let client: HttpClient;
  let http: HttpTestingController;

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(withInterceptors([authInterceptor])),
        provideHttpClientTesting(),
      ],
    });
    client = TestBed.inject(HttpClient);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    http.verify();
    localStorage.clear();
  });

  it('adds W3C trace headers even to unauthenticated login requests', () => {
    client.post('/api/v1/auth/login', {}).subscribe();

    const request = http.expectOne('/api/v1/auth/login');
    const requestId = request.request.headers.get('X-Request-ID');
    const traceparent = request.request.headers.get('traceparent');
    expect(requestId).toMatch(/^[0-9a-f]{32}$/);
    expect(traceparent).toMatch(new RegExp(`^00-${requestId}-[0-9a-f]{16}-01$`));
    expect(request.request.headers.has('Authorization')).toBe(false);
    request.flush({ data: {} });
  });

  it('keeps bearer auth while adding correlation headers', () => {
    localStorage.setItem('admin_token', 'token-value');
    client.get('/api/v1/admin/stats').subscribe();

    const request = http.expectOne('/api/v1/admin/stats');
    expect(request.request.headers.get('Authorization')).toBe('Bearer token-value');
    expect(request.request.headers.get('X-Request-ID')).toMatch(/^[0-9a-f]{32}$/);
    request.flush({ data: {} });
  });

  it('retains a client reference when the backend cannot respond', () => {
    const consoleError = vi.spyOn(console, 'error').mockImplementation(() => undefined);
    let capturedReference: string | null = null;
    client.get('/api/v1/admin/stats').subscribe({
      error: (error: unknown) => {
        capturedReference = apiErrorReference(error as HttpErrorResponse);
      },
    });

    const request = http.expectOne('/api/v1/admin/stats');
    const requestId = request.request.headers.get('X-Request-ID');
    request.error(new ProgressEvent('network error'));

    expect(capturedReference).toBe(requestId);
    expect(consoleError).toHaveBeenCalledWith(
      'api_request_failed',
      expect.objectContaining({ requestId, status: 0 }),
    );
    consoleError.mockRestore();
  });
});
