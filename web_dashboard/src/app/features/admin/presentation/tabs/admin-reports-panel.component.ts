import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { API_BASE_URL } from '../../../../core/config/api-base-url';
import { resolveMediaUrl } from '../../../../core/config/media-url';
import { AdminReportsStore } from '../../application/admin-reports.store';
import type {
  ContentReportReason,
  ContentReportStatus,
  ContentReportTarget,
} from '../../domain/admin.models';
import {
  REPORT_REASONS,
  reasonSummary,
  reportTargetLabel,
  reportTargetTitle,
} from '../../domain/content-reports';

/**
 * Reported reviews, questions and chat messages: what reporters said, the content as it is
 * now, and dismiss, remove or remove-photo actions.
 */
@Component({
  selector: 'app-admin-reports-panel',
  imports: [DatePipe],
  templateUrl: './admin-reports-panel.component.html',
  providers: [AdminReportsStore],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminReportsPanelComponent {
  readonly store = inject(AdminReportsStore);
  private readonly apiBaseUrl = inject(API_BASE_URL);
  readonly reasons = REPORT_REASONS;
  readonly reasonSummary = reasonSummary;
  readonly targetLabel = reportTargetLabel;
  readonly targetTitle = reportTargetTitle;
  readonly statuses: readonly { value: ContentReportStatus; label: string }[] = [
    { value: 'open', label: 'Open' },
    { value: 'dismissed', label: 'Dismissed' },
    { value: 'actioned', label: 'Removed' },
  ];

  constructor() {
    this.store.load();
  }

  photoUrl(reference: string): string {
    return resolveMediaUrl(reference, this.apiBaseUrl);
  }

  selected(event: Event): string {
    return (event.target as HTMLSelectElement).value;
  }

  asStatus(value: string): ContentReportStatus {
    return value as ContentReportStatus;
  }

  asType(value: string): ContentReportTarget | '' {
    return value as ContentReportTarget | '';
  }

  asReason(value: string): ContentReportReason {
    return value as ContentReportReason;
  }
}
