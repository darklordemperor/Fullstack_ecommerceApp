import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { AdminFlashSaleFilter, AdminFlashSaleModel } from '../../domain/admin.models';

/** Every seller's flash sales, filterable by status, with audited cancel. */
@Component({
  selector: 'app-admin-flash-sales-panel',
  imports: [DatePipe],
  templateUrl: './admin-flash-sales-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminFlashSalesPanelComponent {
  readonly store = inject(AdminDashboardStore);
  readonly filters: readonly AdminFlashSaleFilter[] = [
    'all',
    'active',
    'scheduled',
    'ended',
    'cancelled',
  ];
  private readonly labels: Record<AdminFlashSaleModel['status'], string> = {
    scheduled: 'Scheduled',
    active: 'Running',
    sold_out: 'Sold out',
    ended: 'Ended',
    cancelled: 'Cancelled',
  };

  constructor() {
    this.store.loadFlashSales();
  }

  filter(value: string): void {
    this.store.flashSaleFilter.set(value as AdminFlashSaleFilter);
    this.store.loadFlashSales(1);
  }

  statusLabel(sale: AdminFlashSaleModel): string {
    return this.labels[sale.status] ?? sale.status;
  }

  /** Scheduled and running sales (including sold out) can be cancelled. */
  canCancel(sale: AdminFlashSaleModel): boolean {
    return sale.status === 'scheduled' || sale.status === 'active' || sale.status === 'sold_out';
  }
}
