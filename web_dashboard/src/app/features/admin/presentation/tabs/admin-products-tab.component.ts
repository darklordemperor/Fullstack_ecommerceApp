import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { API_BASE_URL } from '../../../../core/config/api-base-url';
import type { ProductModel } from '../../domain/admin.models';
import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { formatCurrency, productImage } from '../admin-view';
import { AdminBannersPanelComponent } from './admin-banners-panel.component';
import { AdminCategoriesPanelComponent } from './admin-categories-panel.component';

@Component({
  selector: 'app-admin-products-tab',
  imports: [AdminBannersPanelComponent, AdminCategoriesPanelComponent],
  templateUrl: './admin-products-tab.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminProductsTabComponent {
  readonly store = inject(AdminDashboardStore);
  private readonly apiBaseUrl = inject(API_BASE_URL);
  readonly formatCurrency = formatCurrency;
  readonly productImage = (product: ProductModel): string => productImage(product, this.apiBaseUrl);
}
