import { CommonModule } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { formatDate, formatSatang } from '../admin-view';

@Component({
  selector: 'app-admin-refunds-panel',
  imports: [CommonModule],
  templateUrl: './admin-refunds-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminRefundsPanelComponent {
  readonly store = inject(AdminDashboardStore);
  readonly formatDate = formatDate;
  readonly formatSatang = formatSatang;
}
