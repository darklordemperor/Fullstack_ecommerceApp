import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { API_BASE_URL } from '../../../../core/config/api-base-url';
import { resolveMediaUrl } from '../../../../core/config/media-url';
import { AdminReturnsStore } from '../../application/admin-returns.store';
import { formatBahtExact } from '../../domain/admin-display';
import type { ReturnListFilter } from '../../domain/admin.models';
import {
  daysWaiting,
  returnIsOpen,
  returnItemsLabel,
  returnStatusLabel,
  returnSummary,
} from '../../domain/returns';

/** Returns and exchanges across shops, with how long open ones have waited. */
@Component({
  selector: 'app-admin-returns-panel',
  imports: [DatePipe],
  templateUrl: './admin-returns-panel.component.html',
  providers: [AdminReturnsStore],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminReturnsPanelComponent {
  readonly store = inject(AdminReturnsStore);
  private readonly apiBaseUrl = inject(API_BASE_URL);
  readonly statusLabel = returnStatusLabel;
  readonly summary = returnSummary;
  readonly itemsLabel = returnItemsLabel;
  readonly isOpen = returnIsOpen;
  readonly daysWaiting = daysWaiting;
  readonly money = formatBahtExact;
  readonly filters: readonly { value: ReturnListFilter; label: string }[] = [
    { value: 'open', label: 'Open' },
    { value: 'closed', label: 'Closed' },
    { value: 'all', label: 'All' },
  ];

  constructor() {
    this.store.load();
  }

  photoUrl(reference: string): string {
    return resolveMediaUrl(reference, this.apiBaseUrl);
  }

  selected(event: Event): ReturnListFilter {
    return (event.target as HTMLSelectElement).value as ReturnListFilter;
  }
}
