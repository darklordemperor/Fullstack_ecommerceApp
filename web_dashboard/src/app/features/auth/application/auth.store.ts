import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { TokenStorage } from '../../../core/auth/token-storage.service';
import { apiErrorMessage } from '../../../core/http/api-error-message';
import type { UserModel } from '../../../shared/domain/user.model';
import { AdminSessionStorage } from '../data-access/admin-session-storage.service';
import { AuthApiService } from '../data-access/auth-api.service';

@Injectable({ providedIn: 'root' })
export class AuthStore {
  private readonly api = inject(AuthApiService);
  private readonly destroyRef = inject(DestroyRef);
  private readonly storage = inject(AdminSessionStorage);
  private readonly tokens = inject(TokenStorage);

  readonly token = signal(this.tokens.token());
  readonly user = signal<UserModel | null>(this.storage.user());
  readonly loading = signal(false);
  readonly error = signal('');
  /** The password was right and the account also needs a code. */
  readonly needsCode = signal(false);
  readonly isLoggedIn = computed(() => Boolean(this.token()));
  readonly isAdmin = computed(() => this.user()?.role.includes('admin') ?? false);
  readonly isSeller = computed(() => this.user()?.role.includes('seller') ?? false);

  login(email: string, password: string, code = ''): void {
    this.error.set('');
    this.loading.set(true);
    this.api
      .login(email, password, code)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          if (!result.user.role.some((role) => role === 'admin' || role === 'seller')) {
            this.error.set('This account does not have dashboard access.');
            this.loading.set(false);
            return;
          }
          this.storage.save(result);
          this.token.set(result.token);
          this.user.set(result.user);
          this.needsCode.set(false);
          this.loading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          const body = error.error as { code?: string } | null;
          if (body?.code === 'two_factor_required') this.needsCode.set(true);
          else this.error.set(apiErrorMessage(error, 'Unable to sign in.'));
          this.loading.set(false);
        },
      });
  }

  logout(): void {
    this.storage.clear();
    this.token.set('');
    this.user.set(null);
    this.error.set('');
  }
}
