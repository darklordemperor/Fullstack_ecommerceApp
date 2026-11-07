import { TestBed } from '@angular/core/testing';

import { TokenStorage } from './token-storage.service';

describe('TokenStorage', () => {
  beforeEach(() => localStorage.clear());

  it('saves, reads, and clears browser tokens', () => {
    const storage = TestBed.inject(TokenStorage);
    expect(storage.token()).toBe('');

    storage.save('access-token', 'refresh-token');
    expect(storage.token()).toBe('access-token');
    expect(localStorage.getItem('admin_refresh_token')).toBe('refresh-token');

    storage.clear();
    expect(storage.token()).toBe('');
    expect(localStorage.getItem('admin_refresh_token')).toBeNull();
  });
});
