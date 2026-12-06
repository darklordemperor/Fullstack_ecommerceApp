import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { SellerApiService } from '../data-access/seller-api.service';
import type { InventoryMovementModel, PageMeta } from '../domain/inventory-movement.model';
import type { RestockDemandModel } from '../domain/restock-demand.model';

@Injectable()
export class SellerDashboardStore {
  private readonly api = inject(SellerApiService);
  private readonly destroyRef = inject(DestroyRef);

  readonly loading = signal(false);
  readonly error = signal('');
  readonly movements = signal<InventoryMovementModel[]>([]);
  readonly meta = signal<PageMeta>(this.emptyMeta());

  // Restock demand loads on its own so a failure there leaves the ledger usable.
  readonly demandLoading = signal(false);
  readonly demandError = signal('');
  readonly demand = signal<RestockDemandModel[]>([]);
  readonly demandMeta = signal<PageMeta>(this.emptyMeta(10));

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

  loadDemand(page = 1): void {
    this.demandLoading.set(true);
    this.demandError.set('');
    this.api
      .restockDemand(page)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.demand.set(result.items);
          this.demandMeta.set(result.meta);
          this.demandLoading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          this.demandError.set(apiErrorMessage(error, 'Unable to load restock demand.'));
          this.demandLoading.set(false);
        },
      });
  }

  reset(): void {
    this.movements.set([]);
    this.meta.set(this.emptyMeta());
    this.error.set('');
    this.demand.set([]);
    this.demandMeta.set(this.emptyMeta(10));
    this.demandError.set('');
  }

  private emptyMeta(limit = 20): PageMeta {
    return { page: 1, limit, total: 0, total_pages: 0 };
  }
}
