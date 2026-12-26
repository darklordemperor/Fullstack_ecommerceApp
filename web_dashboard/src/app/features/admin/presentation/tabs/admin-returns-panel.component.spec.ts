import { ComponentFixture, TestBed } from '@angular/core/testing';
import { of } from 'rxjs';

import { AdminApiService } from '../../data-access/admin-api.service';
import type { ReturnRequestModel } from '../../domain/admin.models';
import { AdminReturnsPanelComponent } from './admin-returns-panel.component';

describe('AdminReturnsPanelComponent', () => {
  const meta = { page: 1, limit: 50, total: 2, total_pages: 1 };
  let api: Record<string, ReturnType<typeof vi.fn>>;
  let fixture: ComponentFixture<AdminReturnsPanelComponent>;

  beforeEach(async () => {
    vi.useFakeTimers({ toFake: ['Date'] });
    vi.setSystemTime(new Date('2026-12-11T12:00:00Z'));
    api = { returns: vi.fn(() => of({ items: [waiting(), refunded()], meta })) };
    await TestBed.configureTestingModule({
      imports: [AdminReturnsPanelComponent],
      providers: [{ provide: AdminApiService, useValue: api }],
    }).compileComponents();
    fixture = TestBed.createComponent(AdminReturnsPanelComponent);
    fixture.detectChanges();
  });

  afterEach(() => vi.useRealTimers());

  const root = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const text = (): string => root().textContent?.replace(/\s+/g, ' ') ?? '';

  it('lists returns with how long open ones waited and the refund they opened', () => {
    expect(api['returns']).toHaveBeenCalledWith(1, 'open');
    expect(text()).toContain('Order o-open');
    expect(text()).toContain('Lamp Shop · from Ada');
    expect(text()).toContain('Refund · Arrived damaged');
    expect(text()).toContain('On its way back');
    expect(text()).toContain('Return parcel: Kerry K1');
    expect(text()).toContain('No change for 4 days');
    expect(text()).toContain('Part of the order: 1 × Desk Lamp (White)');
    expect(text()).toContain('Refund ฿50.00');
    expect(text()).toContain('Refund request opened');
    expect(text()).toContain('Refund request rf1: decide it in Refunds.');
    expect(text()).toContain('Back in stock Dec 9, 2026');
    expect(text()).toContain('2 returns');
    const photo = root().querySelector('[aria-label="Photos of the return"] a');
    expect(photo?.getAttribute('href')).toContain('/media/r1.jpg');
    expect(photo?.querySelector('img')?.getAttribute('src')).toContain('/media/r1-thumb.jpg');
  });

  it('switches the filter', () => {
    const select = root().querySelector('select') as HTMLSelectElement;
    select.value = 'all';
    select.dispatchEvent(new Event('change'));
    expect(api['returns']).toHaveBeenLastCalledWith(1, 'all');
  });
});

function waiting(): ReturnRequestModel {
  return {
    id: 'r1',
    order_id: 'o-open',
    seller_id: 's1',
    shop_name: 'Lamp Shop',
    customer_name: 'Ada',
    kind: 'refund',
    reason: 'damaged',
    status: 'shipped_back',
    photos: [{ url: '/media/r1.jpg', thumbnail_url: '/media/r1-thumb.jpg' }],
    return_carrier: 'Kerry',
    return_tracking: 'K1',
    order_total_satang: 15000,
    partial: true,
    refund_satang: 5000,
    items: [
      {
        product_id: 'p1',
        name: 'Desk Lamp',
        variant_name: 'White',
        quantity: 1,
        price_satang: 5000,
      },
    ],
    created_at: '2026-12-05T00:00:00Z',
    updated_at: '2026-12-07T09:00:00Z',
  };
}

function refunded(): ReturnRequestModel {
  return {
    ...waiting(),
    id: 'r2',
    order_id: 'o-done',
    status: 'refund_requested',
    refund_request_id: 'rf1',
    restocked_at: '2026-12-09T00:00:00Z',
    resolved_at: '2026-12-08T00:00:00Z',
  };
}
