import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { formatCurrency, productImage } from '../admin-view';

@Component({
  selector: 'app-admin-products-tab',
  templateUrl: './admin-products-tab.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminProductsTabComponent {
  readonly store = inject(AdminDashboardStore);
  readonly formatCurrency = formatCurrency;
  readonly productImage = productImage;
}
