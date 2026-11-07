import { CommonModule } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import {
  couponRemainingBudget,
  couponRemainingUses,
  formatDate,
  formatSatang,
} from '../admin-view';

@Component({
  selector: 'app-admin-coupons-panel',
  imports: [CommonModule, FormsModule],
  templateUrl: './admin-coupons-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminCouponsPanelComponent {
  readonly store = inject(AdminDashboardStore);
  readonly couponRemainingBudget = couponRemainingBudget;
  readonly couponRemainingUses = couponRemainingUses;
  readonly formatDate = formatDate;
  readonly formatSatang = formatSatang;
}
