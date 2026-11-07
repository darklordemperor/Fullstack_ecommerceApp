import { CommonModule } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';

@Component({
  selector: 'app-admin-support-panel',
  imports: [CommonModule],
  templateUrl: './admin-support-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminSupportPanelComponent {
  readonly store = inject(AdminDashboardStore);
}
