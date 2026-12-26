import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import type { Observable, Subscription } from 'rxjs';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { AdminApiService } from '../data-access/admin-api.service';
import type {
  ContentReportReason,
  ContentReportStatus,
  ContentReportTarget,
  PageMeta,
  ReportedContentModel,
} from '../domain/admin.models';
import { reportReasonLabel, topReason } from '../domain/content-reports';

/**
 * The queue of reported reviews, questions and chat messages. Reported content stays
 * public until an admin removes it; dismissing keeps it. Removals are
 * audited and the author is told the chosen reason.
 */
@Injectable()
export class AdminReportsStore {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);
  private request?: Subscription;

  readonly status = signal<ContentReportStatus>('open');
  readonly type = signal<ContentReportTarget | ''>('');
  readonly rows = signal<ReportedContentModel[]>([]);
  readonly meta = signal<PageMeta>({ page: 1, limit: 50, total: 0, total_pages: 0 });
  readonly loading = signal(false);
  /** The item an action is running for. */
  readonly busy = signal('');
  readonly error = signal('');
  readonly notice = signal('');
  /** The removal reason chosen per item; the top reported reason by default. */
  readonly reasons = signal<Record<string, ContentReportReason>>({});

  load(page = 1): void {
    this.loading.set(true);
    this.request?.unsubscribe();
    this.request = this.api
      .reports(page, this.status(), this.type())
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (result) => {
          this.rows.set(result.items);
          this.meta.set(result.meta);
          this.loading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load reports.'));
          this.loading.set(false);
        },
      });
  }

  setStatus(status: ContentReportStatus): void {
    this.status.set(status);
    this.load(1);
  }

  setType(type: ContentReportTarget | ''): void {
    this.type.set(type);
    this.load(1);
  }

  reasonFor(row: ReportedContentModel): ContentReportReason {
    return this.reasons()[row.target_id] ?? topReason(row.reasons);
  }

  chooseReason(row: ReportedContentModel, reason: ContentReportReason): void {
    this.reasons.update((current) => ({ ...current, [row.target_id]: reason }));
  }

  /** Closes the item's reports and keeps it. */
  dismiss(row: ReportedContentModel): void {
    this.run(
      row,
      this.api.dismissReports(row.target_type, row.target_id),
      'Reports dismissed; the content stays public.',
    );
  }

  /** Removes the review, question, chat message or shop news after confirmation. */
  remove(row: ReportedContentModel): void {
    const reason = this.reasonFor(row);
    const what = {
      review: 'review',
      question: 'question and its answer',
      chat_message: 'chat message',
      shop_news: 'shop news',
    }[row.target_type];
    if (
      !window.confirm(
        `Remove this ${what}? The author is told it broke the rules (${reportReasonLabel(reason)}).`,
      )
    ) {
      return;
    }
    const request = {
      review: () => this.api.deleteReview(row.target_id, reason),
      question: () => this.api.deleteQuestion(row.target_id, reason),
      chat_message: () => this.api.deleteChatMessage(row.target_id, reason),
      shop_news: () => this.api.deleteShopNews(row.target_id, reason),
    }[row.target_type]();
    this.run(row, request, `The ${what} was removed and its author notified.`);
  }

  /** Removes one photo from a review after confirmation. */
  removePhoto(row: ReportedContentModel, url: string): void {
    const reason = this.reasonFor(row);
    if (!window.confirm(`Remove this photo (${reportReasonLabel(reason)})? The review stays.`)) {
      return;
    }
    this.run(
      row,
      this.api.deleteReviewPhoto(row.target_id, url, reason),
      'The photo was removed and the author notified.',
    );
  }

  /** Removes the shop's reply from a review after confirmation. */
  removeReply(row: ReportedContentModel): void {
    const reason = this.reasonFor(row);
    if (
      !window.confirm(`Remove the shop's reply (${reportReasonLabel(reason)})? The review stays.`)
    ) {
      return;
    }
    this.run(
      row,
      this.api.deleteReviewReply(row.target_id, reason),
      'The reply was removed and the shop notified.',
    );
  }

  private run(row: ReportedContentModel, request: Observable<unknown>, done: string): void {
    this.busy.set(row.target_id);
    this.error.set('');
    this.notice.set('');
    request.pipe(takeUntilDestroyed(this.destroyRef)).subscribe({
      next: () => {
        this.busy.set('');
        this.notice.set(done);
        this.load(this.meta().page);
      },
      error: (error: HttpErrorResponse) => {
        this.error.set(apiErrorMessage(error, 'The action failed; reload and try again.'));
        this.busy.set('');
      },
    });
  }
}
