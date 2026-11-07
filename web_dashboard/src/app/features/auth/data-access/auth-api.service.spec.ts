import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { API_BASE_URL } from '../../../core/config/api-base-url';
import { AuthApiService } from './auth-api.service';

describe('AuthApiService', () => {
  it('posts credentials and unwraps the login result', () => {
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(),
        provideHttpClientTesting(),
        { provide: API_BASE_URL, useValue: 'https://api.example.com/api/v1' },
      ],
    });
    const api = TestBed.inject(AuthApiService);
    const http = TestBed.inject(HttpTestingController);
    let token = '';

    api.login('admin@example.com', 'password').subscribe((result) => (token = result.token));
    const request = http.expectOne('https://api.example.com/api/v1/auth/login');
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({ email: 'admin@example.com', password: 'password' });
    request.flush({
      data: {
        token: 'access-token',
        refresh_token: 'refresh-token',
        user: { id: 'admin-1', role: ['admin'] },
      },
    });

    expect(token).toBe('access-token');
    http.verify();
  });
});
