import { Injectable, inject } from '@angular/core';

import { TokenStorage } from '../../../core/auth/token-storage.service';
import type { UserModel } from '../../../shared/domain/user.model';
import type { LoginResult } from '../domain/login-result.model';

const userKey = 'admin_user';

@Injectable({ providedIn: 'root' })
export class AdminSessionStorage {
  private readonly tokens = inject(TokenStorage);

  user(): UserModel | null {
    const value = localStorage.getItem(userKey);
    if (!value) return null;
    try {
      return JSON.parse(value) as UserModel;
    } catch {
      return null;
    }
  }

  save(result: LoginResult): void {
    this.tokens.save(result.token, result.refresh_token);
    localStorage.setItem(userKey, JSON.stringify(result.user));
  }

  clear(): void {
    this.tokens.clear();
    localStorage.removeItem(userKey);
  }
}
