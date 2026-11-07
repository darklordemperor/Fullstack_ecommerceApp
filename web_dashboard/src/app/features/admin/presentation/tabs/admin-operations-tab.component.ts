import { ChangeDetectionStrategy, Component } from '@angular/core';

import { AdminCouponsPanelComponent } from './admin-coupons-panel.component';
import { AdminMonitoringPanelComponent } from './admin-monitoring-panel.component';
import { AdminRefundsPanelComponent } from './admin-refunds-panel.component';
import { AdminSupportPanelComponent } from './admin-support-panel.component';

@Component({
  selector: 'app-admin-operations-tab',
  imports: [
    AdminMonitoringPanelComponent,
    AdminCouponsPanelComponent,
    AdminSupportPanelComponent,
    AdminRefundsPanelComponent,
  ],
  templateUrl: './admin-operations-tab.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminOperationsTabComponent {}
