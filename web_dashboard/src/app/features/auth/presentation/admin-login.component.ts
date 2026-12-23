import { ChangeDetectionStrategy, Component, inject, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { AuthStore } from '../application/auth.store';

@Component({
  selector: 'app-admin-login',
  imports: [FormsModule],
  templateUrl: './admin-login.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminLoginComponent {
  private readonly auth = inject(AuthStore);

  readonly email = signal('admin@example.com');
  readonly password = signal('abc12345');
  readonly code = signal('');
  readonly needsCode = this.auth.needsCode;
  readonly loading = this.auth.loading;
  readonly error = this.auth.error;

  login(): void {
    this.auth.login(this.email(), this.password(), this.needsCode() ? this.code().trim() : '');
  }
}
