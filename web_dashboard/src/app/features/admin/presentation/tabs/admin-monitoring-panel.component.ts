import { CommonModule } from '@angular/common';
import { ChangeDetectionStrategy, Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import type { ReservationReconcileOutcome } from '../../domain/admin.models';
import { formatDate } from '../admin-view';

const reconcileLabels: Record<ReservationReconcileOutcome, string> = {
  released: 'Released to stock',
  committed: 'Committed (paid)',
  waiting_for_payment: 'Waiting for the payment provider',
  not_due: 'Checkout not expired yet',
  nothing_to_do: 'Already settled',
};

@Component({
  selector: 'app-admin-monitoring-panel',
  imports: [CommonModule, FormsModule],
  templateUrl: './admin-monitoring-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminMonitoringPanelComponent implements OnInit {
  readonly store = inject(AdminDashboardStore);
  readonly formatDate = formatDate;

  ngOnInit(): void {
    this.store.loadDeadLetters();
  }

  overdueDuration(seconds: number): string {
    if (seconds < 60) return `${seconds}s`;
    if (seconds < 3600) return `${Math.floor(seconds / 60)}m`;
    return `${Math.floor(seconds / 3600)}h`;
  }

  reconcileLabel(outcome: ReservationReconcileOutcome): string {
    return reconcileLabels[outcome];
  }
}
