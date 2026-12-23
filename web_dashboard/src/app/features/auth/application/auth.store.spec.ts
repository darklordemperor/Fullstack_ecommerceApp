import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { Observable, of, throwError } from 'rxjs';

import { TokenStorage } from '../../../core/auth/token-storage.service';
import type { LoginResult } from '../domain/login-result.model';
import { AdminSessionStorage } from '../data-access/admin-session-storage.service';
import { AuthApiService } from '../data-access/auth-api.service';
import { AuthStore } from './auth.store';

describe('AuthStore', () => {
  let loginResult: Observable<LoginResult>;

  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({
      providers: [
        AuthStore,
        TokenStorage,
        AdminSessionStorage,
        {
          provide: AuthApiService,
          useValue: {
            login: (): Observable<LoginResult> => loginResult,
          },
        },
      ],
    });
  });

  it('persists an authenticated admin session', () => {
    loginResult = of(resultFor(['admin', 'admin_manager']));
    const store = TestBed.inject(AuthStore);

    store.login('admin@example.com', 'password');

    expect(store.isLoggedIn()).toBe(true);
    expect(store.user()?.email).toBe('admin@example.com');
    expect(localStorage.getItem('admin_token')).toBe('access-token');
  });

  it('persists an authenticated seller session', () => {
    loginResult = of(resultFor(['seller']));
    const store = TestBed.inject(AuthStore);

    store.login('seller@example.com', 'password');

    expect(store.isLoggedIn()).toBe(true);
    expect(store.isSeller()).toBe(true);
    expect(store.isAdmin()).toBe(false);
  });

  it('asks for a code when the account uses two-step sign-in', () => {
    loginResult = throwError(
      () => new HttpErrorResponse({ status: 401, error: { code: 'two_factor_required' } }),
    );
    const store = TestBed.inject(AuthStore);

    store.login('admin@example.com', 'password');
    expect(store.needsCode()).toBe(true);
    expect(store.error()).toBe('');

    loginResult = of(resultFor(['admin']));
    store.login('admin@example.com', 'password', '123456');
    expect(store.isLoggedIn()).toBe(true);
    expect(store.needsCode()).toBe(false);
  });

  it('rejects a valid account without an operations role', () => {
    loginResult = of(resultFor(['customer']));
    const store = TestBed.inject(AuthStore);

    store.login('customer@example.com', 'password');

    expect(store.isLoggedIn()).toBe(false);
    expect(store.error()).toContain('does not have dashboard access');
    expect(localStorage.getItem('admin_token')).toBeNull();
  });

  it('surfaces connection failures without creating a session', () => {
    loginResult = throwError(
      () => new HttpErrorResponse({ status: 0, statusText: 'Network error' }),
    );
    const store = TestBed.inject(AuthStore);

    store.login('admin@example.com', 'password');

    expect(store.loading()).toBe(false);
    expect(store.error()).toContain('Cannot connect to backend');
    expect(store.isLoggedIn()).toBe(false);
  });

  it('clears authenticated state on logout', () => {
    loginResult = of(resultFor(['admin']));
    const store = TestBed.inject(AuthStore);
    store.login('admin@example.com', 'password');

    store.logout();

    expect(store.isLoggedIn()).toBe(false);
    expect(store.user()).toBeNull();
    expect(localStorage.getItem('admin_token')).toBeNull();
  });
});

function resultFor(role: string[]): LoginResult {
  return {
    token: 'access-token',
    refresh_token: 'refresh-token',
    user: {
      id: 'admin-1',
      name: 'Admin',
      lastname: 'User',
      age: 30,
      email: 'admin@example.com',
      role,
      banned: false,
    },
  };
}
