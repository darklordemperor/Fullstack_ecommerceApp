import { HttpErrorResponse } from '@angular/common/http';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';

import { AdminApiService } from '../../data-access/admin-api.service';
import { AdminPayoutsPanelComponent } from './admin-payouts-panel.component';

describe('AdminPayoutsPanelComponent', () => {
  let api: ReturnType<typeof payoutApi>;
  let fixture: ComponentFixture<AdminPayoutsPanelComponent>;

  beforeEach(async () => {
    api = payoutApi();
    await TestBed.configureTestingModule({
      imports: [AdminPayoutsPanelComponent],
      providers: [{ provide: AdminApiService, useValue: api }],
    }).compileComponents();
    fixture = TestBed.createComponent(AdminPayoutsPanelComponent);
    fixture.detectChanges();
  });

  afterEach(() => vi.restoreAllMocks());

  const text = (): string =>
    (fixture.nativeElement as HTMLElement).textContent?.replace(/\s+/g, ' ') ?? '';
  const button = (label: string): HTMLButtonElement =>
    [...(fixture.nativeElement as HTMLElement).querySelectorAll('button')].find(
      (item) => item.textContent?.trim() === label,
    ) as HTMLButtonElement;
  const type = (selector: string, value: string): void => {
    const field = (fixture.nativeElement as HTMLElement).querySelector(selector) as
      HTMLInputElement | HTMLTextAreaElement;
    field.value = value;
    field.dispatchEvent(new Event('input'));
  };

  it('lists balances and payout history with paging', () => {
    expect(api.payoutBalances).toHaveBeenCalledWith(1);
    expect(api.payouts).toHaveBeenCalledWith(1, '');
    expect(text()).toContain('Lamp Shop');
    expect(text()).toContain('1,250.50');
    expect(text()).toContain('No payout account');
    expect(text()).toContain('Reference SCB-777');
    expect(text()).toContain('finance@example.com');
    expect(text()).toContain('Page 1 of 2 · 51 sellers');

    button('Next').click();
    expect(api.payoutBalances).toHaveBeenLastCalledWith(2);

    button('History').click();
    fixture.detectChanges();
    expect(api.payouts).toHaveBeenLastCalledWith(1, 'seller-1');
    button('All sellers').click();
    expect(api.payouts).toHaveBeenLastCalledWith(1, '');
  });

  it('loads the full payout account and prefills the available balance', () => {
    button('Record payout').click();
    fixture.detectChanges();

    expect(api.sellerPayoutAccount).toHaveBeenCalledWith('seller-1');
    expect(text()).toContain('KBank');
    expect(text()).toContain('1234567890');
    expect(text()).toContain('recorded in the admin audit log');
    const amount = fixture.nativeElement.querySelector(
      'input[inputmode="decimal"]',
    ) as HTMLInputElement;
    expect(amount.value).toBe('1250.50');

    button('Cancel').click();
    fixture.detectChanges();
    expect(text()).not.toContain('1234567890');
  });

  it('records a confirmed payout with the transfer reference', () => {
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    button('Record payout').click();
    fixture.detectChanges();
    type('input[inputmode="decimal"]', '1000');
    type('input[placeholder="Bank transfer reference"]', 'KBANK-123');
    type('textarea', 'December');

    button('Confirm payout').click();
    fixture.detectChanges();

    expect(api.recordPayout).toHaveBeenCalledWith({
      seller_id: 'seller-1',
      amount_satang: 100000,
      reference: 'KBANK-123',
      note: 'December',
    });
    expect(fixture.nativeElement.querySelector('[role="status"]').textContent).toContain(
      'KBANK-123',
    );
  });

  it('shows a clear message when the balance changed', () => {
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    api.recordPayout.mockReturnValue(
      throwError(
        () =>
          new HttpErrorResponse({
            status: 409,
            error: { error: 'payout exceeds balance', code: 'payout_exceeds_balance' },
          }),
      ),
    );
    button('Record payout').click();
    fixture.detectChanges();
    type('input[placeholder="Bank transfer reference"]', 'KBANK-123');

    button('Confirm payout').click();
    fixture.detectChanges();

    expect(fixture.nativeElement.querySelector('[role="alert"]').textContent).toContain(
      "more than the seller's available balance",
    );
  });

  it('blocks recording when the seller has no payout account', () => {
    api.sellerPayoutAccount.mockReturnValue(
      throwError(() => new HttpErrorResponse({ status: 404, error: { code: 'not_found' } })),
    );
    button('Record payout').click();
    fixture.detectChanges();

    expect(text()).toContain('has not added a payout account');
    expect(button('Confirm payout').disabled).toBe(true);
  });
});

function payoutApi() {
  return {
    payoutBalances: vi.fn(() =>
      of({
        items: [
          {
            seller_id: 'seller-1',
            seller_name: 'Lamp Shop',
            available_satang: 125050,
            pending_satang: 4000,
            has_payout_account: true,
          },
          {
            seller_id: 'seller-2',
            seller_name: 'Tea House',
            available_satang: 9900,
            pending_satang: 0,
            has_payout_account: false,
          },
        ],
        meta: { page: 1, limit: 50, total: 51, total_pages: 2 },
      }),
    ),
    payouts: vi.fn(() =>
      of({
        items: [
          {
            id: 'payout-1',
            seller_id: 'seller-1',
            seller_name: 'Lamp Shop',
            amount_satang: 50000,
            reference: 'SCB-777',
            note: 'November',
            created_by_email: 'finance@example.com',
            created_at: '2026-12-02T00:00:00Z',
          },
        ],
        meta: { page: 1, limit: 50, total: 1, total_pages: 1 },
      }),
    ),
    sellerPayoutAccount: vi.fn(() =>
      of({
        bank_name: 'KBank',
        account_name: 'Lamp Shop Co.',
        account_number: '1234567890',
        updated_at: '2026-12-01T00:00:00Z',
      }),
    ),
    recordPayout: vi.fn(() =>
      of({
        id: 'payout-2',
        seller_id: 'seller-1',
        seller_name: 'Lamp Shop',
        amount_satang: 100000,
        reference: 'KBANK-123',
        note: 'December',
        created_by_email: 'finance@example.com',
        created_at: '2026-12-09T00:00:00Z',
      }),
    ),
  };
}
