import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';

import { AdminApiService } from '../data-access/admin-api.service';
import type { ReportedContentModel } from '../domain/admin.models';
import { AdminReportsStore } from './admin-reports.store';

describe('AdminReportsStore', () => {
  const meta = { page: 1, limit: 50, total: 1, total_pages: 1 };
  let api: Record<string, ReturnType<typeof vi.fn>>;
  let store: AdminReportsStore;

  beforeEach(() => {
    api = {
      reports: vi.fn(() => of({ items: [reportedReview()], meta })),
      dismissReports: vi.fn(() => of({ data: null })),
      deleteReview: vi.fn(() => of({ data: null })),
      deleteQuestion: vi.fn(() => of({ data: null })),
      deleteReviewPhoto: vi.fn(() => of({ data: null })),
      deleteReviewReply: vi.fn(() => of({ data: null })),
      deleteChatMessage: vi.fn(() => of({ data: null })),
    };
    TestBed.configureTestingModule({
      providers: [AdminReportsStore, { provide: AdminApiService, useValue: api }],
    });
    store = TestBed.inject(AdminReportsStore);
  });

  afterEach(() => vi.restoreAllMocks());

  it('loads the open queue and filters by status and type', () => {
    store.load();
    expect(api['reports']).toHaveBeenCalledWith(1, 'open', '');
    expect(store.rows()).toHaveLength(1);
    expect(store.loading()).toBe(false);

    store.setStatus('actioned');
    expect(api['reports']).toHaveBeenLastCalledWith(1, 'actioned', '');
    store.setType('question');
    expect(api['reports']).toHaveBeenLastCalledWith(1, 'actioned', 'question');
  });

  it('defaults the removal reason to the top reported reason', () => {
    const row = reportedReview();
    expect(store.reasonFor(row)).toBe('personal_info');
    store.chooseReason(row, 'spam');
    expect(store.reasonFor(row)).toBe('spam');
  });

  it('dismisses, removes and removes photos, then reloads', () => {
    const row = reportedReview();
    const confirm = vi.spyOn(window, 'confirm').mockReturnValue(false);
    store.remove(row);
    expect(api['deleteReview']).not.toHaveBeenCalled();

    confirm.mockReturnValue(true);
    store.remove(row);
    expect(api['deleteReview']).toHaveBeenCalledWith('r1', 'personal_info');
    expect(store.notice()).toContain('removed');
    store.remove({ ...row, target_type: 'question', target_id: 'q1' });
    expect(api['deleteQuestion']).toHaveBeenCalledWith('q1', 'personal_info');

    store.removePhoto(row, 'https://cdn/a.jpg');
    expect(api['deleteReviewPhoto']).toHaveBeenCalledWith(
      'r1',
      'https://cdn/a.jpg',
      'personal_info',
    );

    store.removeReply(row);
    expect(api['deleteReviewReply']).toHaveBeenCalledWith('r1', 'personal_info');

    store.dismiss(row);
    expect(api['dismissReports']).toHaveBeenCalledWith('review', 'r1');
    expect(store.notice()).toContain('dismissed');
    expect(api['reports']).toHaveBeenCalledTimes(5);
    expect(store.busy()).toBe('');
  });

  it('removes a reported chat message through its own endpoint', () => {
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    store.remove({
      ...reportedReview(),
      target_type: 'chat_message',
      target_id: 'm1',
      conversation_id: 'c1',
    });
    expect(api['deleteChatMessage']).toHaveBeenCalledWith('m1', 'personal_info');
    expect(api['deleteReview']).not.toHaveBeenCalled();
    expect(store.notice()).toBe('The chat message was removed and its author notified.');
  });

  it('shows API errors', () => {
    api['dismissReports'].mockReturnValue(
      throwError(() => new HttpErrorResponse({ status: 404, error: { error: 'nothing open' } })),
    );
    store.dismiss(reportedReview());
    expect(store.error()).toBe('nothing open');
    expect(store.busy()).toBe('');

    api['reports'].mockReturnValue(
      throwError(() => new HttpErrorResponse({ status: 500, error: {} })),
    );
    store.load();
    expect(store.error()).toBe('Unable to load reports.');
  });
});

export function reportedReview(): ReportedContentModel {
  return {
    target_type: 'review',
    target_id: 'r1',
    product_id: 'p1',
    product_name: 'Desk Lamp',
    content_missing: false,
    author_name: 'Ada',
    title: 'Call me',
    rating: 1,
    text: 'Phone 081 234 5678 for a cheaper lamp.',
    photos: [{ url: 'https://cdn/a.jpg', thumbnail_url: 'https://cdn/a-thumb.jpg' }],
    status: 'open',
    report_count: 3,
    reasons: { personal_info: 2, spam: 1 },
    notes: ['A phone number in the review'],
    first_reported_at: '2026-12-08T03:00:00Z',
    last_reported_at: '2026-12-09T03:00:00Z',
  };
}
