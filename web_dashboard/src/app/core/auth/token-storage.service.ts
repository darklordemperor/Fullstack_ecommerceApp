import { Injectable } from '@angular/core';

const tokenKey = 'admin_token';
const refreshTokenKey = 'admin_refresh_token';

@Injectable({ providedIn: 'root' })
export class TokenStorage {
  token(): string {
    return localStorage.getItem(tokenKey) ?? '';
  }

  save(token: string, refreshToken: string): void {
    localStorage.setItem(tokenKey, token);
    localStorage.setItem(refreshTokenKey, refreshToken);
  }

  clear(): void {
    localStorage.removeItem(tokenKey);
    localStorage.removeItem(refreshTokenKey);
  }
}
