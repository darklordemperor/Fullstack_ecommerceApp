import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import type { Subscription } from 'rxjs';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { AdminApiService } from '../data-access/admin-api.service';
import type { PageMeta, ReturnListFilter, ReturnRequestModel } from '../domain/admin.models';

/**
 * Every shop's returns and exchanges, read-only. Open returns come oldest
 * update first so stuck ones lead; a refund return's refund request is
 * decided in the refund queue.
 */
@Injectable()
export class AdminReturnsStore {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);
  private request?: Subscription;

  readonly status = signal<ReturnListFilter>('open');
  readonly rows = signal<ReturnRequestModel[]>([]);
  readonly meta = signal<PageMeta>({ page: 1, limit: 50, total: 0, total_pages: 0 });
  readonly loading = signal(false);
  readonly error = signal('');

  load(page = 1): void {
    this.loading.set(true);
    this.error.set('');
    this.request?.unsubscribe();
    this.request = this.api
      .returns(page, this.status())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.rows.set(result.items);
          this.meta.set(result.meta);
          this.loading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load returns.'));
          this.loading.set(false);
        },
      });
  }

  setStatus(status: ReturnListFilter): void {
    this.status.set(status);
    this.load(1);
  }
}
