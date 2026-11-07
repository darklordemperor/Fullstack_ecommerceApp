import { TestBed } from '@angular/core/testing';

import { TokenStorage } from '../../../core/auth/token-storage.service';
import type { LoginResult } from '../domain/login-result.model';
import { AdminSessionStorage } from './admin-session-storage.service';

describe('AdminSessionStorage', () => {
  beforeEach(() => {
    localStorage.clear();
    TestBed.configureTestingModule({ providers: [AdminSessionStorage, TokenStorage] });
  });

  it('persists and restores a complete admin session', () => {
    const storage = TestBed.inject(AdminSessionStorage);
    storage.save(loginResult());

    expect(storage.user()?.email).toBe('admin@example.com');
    expect(localStorage.getItem('admin_token')).toBe('access-token');

    storage.clear();
    expect(storage.user()).toBeNull();
    expect(localStorage.getItem('admin_token')).toBeNull();
  });

  it('returns null for missing or malformed user data', () => {
    const storage = TestBed.inject(AdminSessionStorage);
    expect(storage.user()).toBeNull();

    localStorage.setItem('admin_user', '{broken');
    expect(storage.user()).toBeNull();
  });
});

function loginResult(): LoginResult {
  return {
    token: 'access-token',
    refresh_token: 'refresh-token',
    user: {
      id: 'admin-1',
      name: 'Admin',
      lastname: 'User',
      age: 30,
      email: 'admin@example.com',
      role: ['admin'],
      banned: false,
    },
  };
}
