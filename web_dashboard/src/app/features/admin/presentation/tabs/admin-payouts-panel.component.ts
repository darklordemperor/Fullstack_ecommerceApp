import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import {
  AdminPayoutsStore,
  PAYOUT_NOTE_MAX_LENGTH,
  PAYOUT_REFERENCE_MAX_LENGTH,
} from '../../application/admin-payouts.store';
import { formatBahtExact } from '../../domain/admin-display';
import { formatDate } from '../admin-view';

/**
 * Seller payout balances, recording a payout already transferred
 * off-platform, and the payout history.
 */
@Component({
  selector: 'app-admin-payouts-panel',
  templateUrl: './admin-payouts-panel.component.html',
  providers: [AdminPayoutsStore],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminPayoutsPanelComponent {
  readonly store = inject(AdminPayoutsStore);
  readonly formatBaht = formatBahtExact;
  readonly formatDate = formatDate;
  readonly referenceMaxLength = PAYOUT_REFERENCE_MAX_LENGTH;
  readonly noteMaxLength = PAYOUT_NOTE_MAX_LENGTH;

  constructor() {
    this.store.loadBalances();
    this.store.loadHistory();
  }

  value(event: Event): string {
    return (event.target as HTMLInputElement | HTMLTextAreaElement).value;
  }
}
