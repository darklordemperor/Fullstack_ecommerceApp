import { CommonModule } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { API_BASE_URL } from '../../../../core/config/api-base-url';
import { resolveMediaUrl } from '../../../../core/config/media-url';
import { AdminDashboardStore } from '../../application/admin-dashboard.store';

@Component({
  selector: 'app-admin-support-panel',
  imports: [CommonModule],
  templateUrl: './admin-support-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminSupportPanelComponent {
  readonly store = inject(AdminDashboardStore);
  private readonly apiBaseUrl = inject(API_BASE_URL);

  photoUrl(reference: string): string {
    return resolveMediaUrl(reference, this.apiBaseUrl);
  }
}
