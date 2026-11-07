import { CommonModule } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import { formatDate } from '../admin-view';

@Component({
  selector: 'app-admin-monitoring-panel',
  imports: [CommonModule, FormsModule],
  templateUrl: './admin-monitoring-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminMonitoringPanelComponent {
  readonly store = inject(AdminDashboardStore);
  readonly formatDate = formatDate;

  overdueDuration(seconds: number): string {
    if (seconds < 60) return `${seconds}s`;
    if (seconds < 3600) return `${Math.floor(seconds / 60)}m`;
    return `${Math.floor(seconds / 3600)}h`;
  }
}
