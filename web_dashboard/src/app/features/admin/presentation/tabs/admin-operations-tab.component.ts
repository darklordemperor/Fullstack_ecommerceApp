import { ChangeDetectionStrategy, Component } from '@angular/core';

import { AdminCouponsPanelComponent } from './admin-coupons-panel.component';
import { AdminFlashSalesPanelComponent } from './admin-flash-sales-panel.component';
import { AdminMonitoringPanelComponent } from './admin-monitoring-panel.component';
import { AdminPayoutsPanelComponent } from './admin-payouts-panel.component';
import { AdminQuestionsPanelComponent } from './admin-questions-panel.component';
import { AdminReportsPanelComponent } from './admin-reports-panel.component';
import { AdminRefundsPanelComponent } from './admin-refunds-panel.component';
import { AdminReturnsPanelComponent } from './admin-returns-panel.component';
import { AdminSupportPanelComponent } from './admin-support-panel.component';

@Component({
  selector: 'app-admin-operations-tab',
  imports: [
    AdminMonitoringPanelComponent,
    AdminCouponsPanelComponent,
    AdminFlashSalesPanelComponent,
    AdminSupportPanelComponent,
    AdminQuestionsPanelComponent,
    AdminReportsPanelComponent,
    AdminReturnsPanelComponent,
    AdminRefundsPanelComponent,
    AdminPayoutsPanelComponent,
  ],
  templateUrl: './admin-operations-tab.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminOperationsTabComponent {}
