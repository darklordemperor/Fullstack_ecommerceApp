import { ComponentFixture, TestBed } from '@angular/core/testing';
import { of } from 'rxjs';

import { AdminApiService } from '../../data-access/admin-api.service';
import type { ReportedContentModel } from '../../domain/admin.models';
import { AdminReportsPanelComponent } from './admin-reports-panel.component';

describe('AdminReportsPanelComponent', () => {
  const meta = { page: 1, limit: 50, total: 2, total_pages: 1 };
  let api: Record<string, ReturnType<typeof vi.fn>>;
  let fixture: ComponentFixture<AdminReportsPanelComponent>;

  beforeEach(async () => {
    api = {
      reports: vi.fn(() => of({ items: [review(), question()], meta })),
      dismissReports: vi.fn(() => of({ data: null })),
      deleteReview: vi.fn(() => of({ data: null })),
      deleteQuestion: vi.fn(() => of({ data: null })),
      deleteReviewPhoto: vi.fn(() => of({ data: null })),
      deleteReviewReply: vi.fn(() => of({ data: null })),
      deleteChatMessage: vi.fn(() => of({ data: null })),
    };
    await TestBed.configureTestingModule({
      imports: [AdminReportsPanelComponent],
      providers: [{ provide: AdminApiService, useValue: api }],
    }).compileComponents();
    fixture = TestBed.createComponent(AdminReportsPanelComponent);
    fixture.detectChanges();
  });

  afterEach(() => vi.restoreAllMocks());

  const root = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const text = (): string => root().textContent?.replace(/\s+/g, ' ') ?? '';
  const button = (label: string): HTMLButtonElement =>
    [...root().querySelectorAll('button')].find(
      (item) => item.textContent?.trim() === label,
    ) as HTMLButtonElement;

  it('shows the reported content, reasons, notes and photos', () => {
    expect(api['reports']).toHaveBeenCalledWith(1, 'open', '');
    expect(text()).toContain('Review · Desk Lamp');
    expect(text()).toContain('1★ Call me');
    expect(text()).toContain('3 reports: 2 × Personal information · 1 × Spam');
    expect(text()).toContain('“A phone number in the review”');
    expect(text()).toContain('Question · Desk Lamp');
    expect(text()).toContain('Seller: Yes, see my site.');
    expect(text()).toContain('2 reported items');
    const photo = root().querySelector('img') as HTMLImageElement;
    expect(photo.alt).toBe('Reported photo 1');
    expect(photo.src).toBe('https://cdn/a-thumb.jpg');
  });

  it('shows a reported chat message without a product and removes it', () => {
    api['reports'].mockReturnValue(
      of({
        items: [
          {
            ...question(),
            target_type: 'chat_message',
            target_id: 'm1',
            conversation_id: 'c1',
            product_id: '',
            product_name: '',
            answer: undefined,
            text: 'Buy at my other shop',
          },
        ],
        meta: { ...meta, total: 1 },
      }),
    );
    fixture.componentInstance.store.load();
    fixture.detectChanges();
    expect(text()).toContain('Chat message · private chat');
    expect(text()).toContain('Buy at my other shop');
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    button('Remove chat message').click();
    expect(api['deleteChatMessage']).toHaveBeenCalledWith('m1', expect.any(String));
  });

  it('removes with the chosen reason, removes photos and dismisses', () => {
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    const reason = root().querySelector('li select') as HTMLSelectElement;
    expect(reason.value).toBe('personal_info');
    reason.value = 'offensive';
    reason.dispatchEvent(new Event('change'));
    button('Remove review').click();
    expect(api['deleteReview']).toHaveBeenCalledWith('r1', 'offensive');

    button('Remove photo 1').click();
    expect(api['deleteReviewPhoto']).toHaveBeenCalledWith('r1', 'https://cdn/a.jpg', 'offensive');

    button('Remove question').click();
    expect(api['deleteQuestion']).toHaveBeenCalledWith('q1', 'spam');

    [...root().querySelectorAll('button')]
      .filter((item) => item.textContent?.trim() === 'Dismiss')[1]
      .click();
    expect(api['dismissReports']).toHaveBeenCalledWith('question', 'q1');
  });

  it('filters by status and type and hides actions on closed reports', () => {
    const [status, type] = [...root().querySelectorAll('select')] as HTMLSelectElement[];
    api['reports'].mockReturnValue(
      of({ items: [{ ...review(), status: 'actioned', content_missing: true }], meta }),
    );
    status.value = 'actioned';
    status.dispatchEvent(new Event('change'));
    type.value = 'review';
    type.dispatchEvent(new Event('change'));
    fixture.detectChanges();
    expect(api['reports']).toHaveBeenLastCalledWith(1, 'actioned', 'review');
    expect(text()).toContain('Already removed.');
    expect(button('Dismiss')).toBeUndefined();
    expect(button('Remove photo 1')).toBeUndefined();
  });

  it('closes reports of content removed some other way', () => {
    api['reports'].mockReturnValue(of({ items: [{ ...question(), content_missing: true }], meta }));
    button('Reload').click();
    fixture.detectChanges();
    button('Close reports').click();
    expect(api['dismissReports']).toHaveBeenCalledWith('question', 'q1');
  });
});

function review(): ReportedContentModel {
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

function question(): ReportedContentModel {
  return {
    target_type: 'question',
    target_id: 'q1',
    product_id: 'p1',
    product_name: 'Desk Lamp',
    content_missing: false,
    author_name: 'Bo',
    text: 'Is there a cheaper shop?',
    answer: 'Yes, see my site.',
    photos: [],
    status: 'open',
    report_count: 1,
    reasons: { spam: 1 },
    notes: [],
    first_reported_at: '2026-12-09T03:00:00Z',
    last_reported_at: '2026-12-09T03:00:00Z',
  };
}
