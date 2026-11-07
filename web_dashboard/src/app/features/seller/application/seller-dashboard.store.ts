import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { SellerApiService } from '../data-access/seller-api.service';
import type { InventoryMovementModel, PageMeta } from '../domain/inventory-movement.model';

@Injectable()
export class SellerDashboardStore {
  private readonly api = inject(SellerApiService);
  private readonly destroyRef = inject(DestroyRef);

  readonly loading = signal(false);
  readonly error = signal('');
  readonly movements = signal<InventoryMovementModel[]>([]);
  readonly meta = signal<PageMeta>(this.emptyMeta());

  load(page = 1): void {
    this.loading.set(true);
    this.error.set('');
    this.api
      .inventoryMovements(page)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.movements.set(result.items);
          this.meta.set(result.meta);
          this.loading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load inventory movements.'));
          this.loading.set(false);
        },
      });
  }

  reset(): void {
    this.movements.set([]);
    this.meta.set(this.emptyMeta());
    this.error.set('');
  }

  private emptyMeta(): PageMeta {
    return { page: 1, limit: 20, total: 0, total_pages: 0 };
  }
}
