import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject, input, output } from '@angular/core';

import type { UserModel } from '../../../shared/domain/user.model';
import { SellerDashboardStore } from '../application/seller-dashboard.store';

@Component({
  selector: 'app-seller-dashboard',
  imports: [DatePipe],
  providers: [SellerDashboardStore],
  templateUrl: './seller-dashboard.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class SellerDashboardComponent {
  readonly seller = input.required<UserModel>();
  readonly logoutRequested = output<void>();
  readonly store = inject(SellerDashboardStore);

  constructor() {
    this.store.load();
    this.store.loadDemand();
  }

  movementLabel(type: 'reserved' | 'committed' | 'released'): string {
    switch (type) {
      case 'reserved':
        return 'Stock reserved';
      case 'committed':
        return 'Payment confirmed';
      case 'released':
        return 'Stock released';
    }
  }

  logout(): void {
    this.store.reset();
    this.logoutRequested.emit();
  }
}
