import { HttpErrorResponse } from '@angular/common/http';
import {
  ChangeDetectionStrategy,
  Component,
  DestroyRef,
  OnInit,
  inject,
  signal,
} from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { FormsModule } from '@angular/forms';
import type { Observable } from 'rxjs';

import { apiErrorMessage } from '../../../../core/http/api-error-message';
import { AdminApiService } from '../../data-access/admin-api.service';
import type { TwoFactorSetupModel, TwoFactorStatusModel } from '../../domain/admin.models';

/** The signed-in admin's own two-step sign-in. */
@Component({
  selector: 'app-admin-two-factor-panel',
  imports: [FormsModule],
  templateUrl: './admin-two-factor-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminTwoFactorPanelComponent implements OnInit {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);

  readonly status = signal<TwoFactorStatusModel | null>(null);
  readonly setup = signal<TwoFactorSetupModel | null>(null);
  readonly recoveryCodes = signal<string[]>([]);
  readonly password = signal('');
  readonly code = signal('');
  readonly busy = signal(false);
  readonly error = signal('');

  ngOnInit(): void {
    this.load();
  }

  start(): void {
    this.run(this.api.setUpTwoFactor(this.password()), (setup) => {
      this.setup.set(setup);
    });
  }

  enable(): void {
    this.run(this.api.enableTwoFactor(this.code()), (codes) => {
      this.setup.set(null);
      this.recoveryCodes.set(codes);
      this.load();
    });
  }

  disable(): void {
    this.run(this.api.disableTwoFactor(this.password(), this.code()), () => {
      this.recoveryCodes.set([]);
      this.load();
    });
  }

  private load(): void {
    this.run(this.api.twoFactor(), (status) => this.status.set(status));
  }

  private run<T>(request: Observable<T>, done: (value: T) => void): void {
    this.busy.set(true);
    this.error.set('');
    request.pipe(takeUntilDestroyed(this.destroyRef)).subscribe({
      next: (value) => {
        this.busy.set(false);
        this.password.set('');
        this.code.set('');
        done(value);
      },
      error: (error: HttpErrorResponse) => {
        this.busy.set(false);
        this.error.set(apiErrorMessage(error, 'Two-step sign-in could not be changed.'));
      },
    });
  }
}
