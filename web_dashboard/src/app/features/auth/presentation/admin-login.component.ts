import { ChangeDetectionStrategy, Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { AuthStore } from '../application/auth.store';
import { SEEDED_ACCOUNT } from './seeded-account';

@Component({
  selector: 'app-admin-login',
  imports: [FormsModule],
  templateUrl: './admin-login.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminLoginComponent {
  private readonly auth = inject(AuthStore);

  readonly seededAccount = inject(SEEDED_ACCOUNT);
  readonly email = signal(this.seededAccount?.email ?? '');
  readonly password = signal(this.seededAccount?.password ?? '');
  readonly code = signal('');
  readonly needsCode = this.auth.needsCode;
  readonly loading = this.auth.loading;
  readonly error = this.auth.error;

  login(): void {
    this.auth.login(this.email(), this.password(), this.needsCode() ? this.code().trim() : '');
  }
}
