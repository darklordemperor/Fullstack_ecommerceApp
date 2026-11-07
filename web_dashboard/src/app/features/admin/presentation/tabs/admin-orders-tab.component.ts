import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { formatDate, formatSatang } from '../admin-view';

@Component({
  selector: 'app-admin-orders-tab',
  imports: [FormsModule],
  templateUrl: './admin-orders-tab.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminOrdersTabComponent {
  readonly store = inject(AdminDashboardStore);
  readonly formatDate = formatDate;
  readonly formatSatang = formatSatang;
}
