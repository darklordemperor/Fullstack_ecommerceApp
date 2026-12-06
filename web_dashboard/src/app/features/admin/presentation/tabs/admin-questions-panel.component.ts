import { DatePipe } from '@angular/common';
import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { AdminDashboardStore } from '../../application/admin-dashboard.store';

/** Moderation of shoppers' public product questions. */
@Component({
  selector: 'app-admin-questions-panel',
  imports: [DatePipe],
  templateUrl: './admin-questions-panel.component.html',
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminQuestionsPanelComponent {
  readonly store = inject(AdminDashboardStore);

  constructor() {
    this.store.loadQuestions();
  }

  search(value: string): void {
    this.store.questionSearch.set(value);
    this.store.loadQuestions(1);
  }
}
