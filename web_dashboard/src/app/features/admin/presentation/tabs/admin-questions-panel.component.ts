import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject, signal } from '@angular/core';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';
import type { ContentReportReason } from '../../domain/admin.models';
import { REPORT_REASONS } from '../../domain/content-reports';

/** Moderation of shoppers' public product questions. */
@Component({
  selector: 'app-admin-questions-panel',
  imports: [DatePipe],
  templateUrl: './admin-questions-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminQuestionsPanelComponent {
  readonly store = inject(AdminDashboardStore);
  readonly reasons = REPORT_REASONS;
  /** The reason the asker is told when a question is removed. */
  readonly removalReason = signal<ContentReportReason>('other');

  constructor() {
    this.store.loadQuestions();
  }

  chooseReason(event: Event): void {
    this.removalReason.set((event.target as HTMLSelectElement).value as ContentReportReason);
  }

  search(value: string): void {
    this.store.questionSearch.set(value);
    this.store.loadQuestions(1);
  }
}
