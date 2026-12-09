import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { Observable, of, throwError } from 'rxjs';

import { AdminApiService } from '../data-access/admin-api.service';
import type {
  PagedData,
  SellerPayoutAccountModel,
  SellerPayoutBalanceModel,
  SellerPayoutModel,
} from '../domain/admin.models';
import { AdminPayoutsStore } from './admin-payouts.store';

describe('AdminPayoutsStore', () => {
  let api: ReturnType<typeof payoutApi>;
  let store: AdminPayoutsStore;

  beforeEach(() => {
    api = payoutApi();
    TestBed.configureTestingModule({
      providers: [AdminPayoutsStore, { provide: AdminApiService, useValue: api }],
    });
    store = TestBed.inject(AdminPayoutsStore);
  });

  afterEach(() => vi.restoreAllMocks());

  it('loads balances and payout history pages', () => {
    store.loadBalances(2);
    store.loadHistory();

    expect(api.payoutBalances).toHaveBeenCalledWith(2);
    expect(api.payouts).toHaveBeenCalledWith(1, '');
    expect(store.balances()).toEqual([balanceFixture()]);
    expect(store.balanceMeta().total).toBe(1);
    expect(store.payouts()).toEqual([payoutFixture()]);
    expect(store.balancesLoading()).toBe(false);
    expect(store.historyLoading()).toBe(false);
  });

  it("narrows the history to one seller and back to every seller's", () => {
    store.showHistoryFor(balanceFixture());
    expect(api.payouts).toHaveBeenLastCalledWith(1, 'seller-1');

    store.showHistoryFor(null);
    expect(api.payouts).toHaveBeenLastCalledWith(1, '');
  });

  it('reloads the current pages', () => {
    store.balanceMeta.set({ page: 2, limit: 50, total: 60, total_pages: 2 });
    store.payoutMeta.set({ page: 3, limit: 50, total: 120, total_pages: 3 });
    store.error.set('old');

    store.refresh();

    expect(store.error()).toBe('');
    expect(api.payoutBalances).toHaveBeenCalledWith(2);
    expect(api.payouts).toHaveBeenCalledWith(3, '');
  });

  it('reports list failures', () => {
    api.payoutBalances.mockReturnValue(failure(500, { error: 'Balances are down' }));
    store.loadBalances();
    expect(store.error()).toBe('Balances are down');
    expect(store.balancesLoading()).toBe(false);

    api.payouts.mockReturnValue(failure(500, {}));
    store.loadHistory();
    expect(store.error()).toBe('Unable to load payout history.');
    expect(store.historyLoading()).toBe(false);
  });

  it('opens the form with the full account and the available balance', () => {
    store.reference.set('stale');

    store.openRecordForm(balanceFixture());

    expect(api.sellerPayoutAccount).toHaveBeenCalledWith('seller-1');
    expect(store.selected()?.seller_id).toBe('seller-1');
    expect(store.accountState()).toBe('loaded');
    expect(store.account()?.account_number).toBe('1234567890');
    expect(store.amountBaht()).toBe('1250.50');
    expect(store.amountSatang()).toBe(125050);
    expect(store.reference()).toBe('');
    expect(store.canRecord()).toBe(true);
  });

  it('says when the seller has no payout account', () => {
    api.sellerPayoutAccount.mockReturnValue(failure(404, { code: 'not_found' }));

    store.openRecordForm(balanceFixture());

    expect(store.accountState()).toBe('missing');
    expect(store.canRecord()).toBe(false);
  });

  it('reports other account load failures', () => {
    api.sellerPayoutAccount.mockReturnValue(failure(500, { error: 'Vault offline' }));

    store.openRecordForm(balanceFixture());

    expect(store.accountState()).toBe('error');
    expect(store.accountError()).toBe('Vault offline');
  });

  it('closes the form', () => {
    store.openRecordForm(balanceFixture());
    store.closeRecordForm();

    expect(store.selected()).toBeNull();
    expect(store.account()).toBeNull();
    expect(store.accountState()).toBe('idle');
  });

  it('records a confirmed payout, then reloads balances and history', () => {
    const confirm = vi.spyOn(window, 'confirm').mockReturnValue(true);
    store.openRecordForm(balanceFixture());
    store.amountBaht.set('1,000.25');
    store.reference.set('  KBANK-123 ');
    store.note.set(' December ');

    store.recordPayout();

    expect(confirm.mock.calls[0]?.[0]).toContain('1,000.25');
    expect(confirm.mock.calls[0]?.[0]).toContain('Lamp Shop');
    expect(confirm.mock.calls[0]?.[0]).toContain('1234567890');
    expect(confirm.mock.calls[0]?.[0]).toContain('does not send money');
    expect(api.recordPayout).toHaveBeenCalledWith({
      seller_id: 'seller-1',
      amount_satang: 100025,
      reference: 'KBANK-123',
      note: 'December',
    });
    expect(store.notice()).toContain('KBANK-123');
    expect(store.selected()).toBeNull();
    expect(store.recording()).toBe(false);
    expect(api.payoutBalances).toHaveBeenCalledTimes(1);
    expect(api.payouts).toHaveBeenCalledWith(1, '');
  });

  it('does nothing when the confirmation is declined', () => {
    vi.spyOn(window, 'confirm').mockReturnValue(false);
    store.openRecordForm(balanceFixture());
    store.reference.set('KBANK-123');

    store.recordPayout();

    expect(api.recordPayout).not.toHaveBeenCalled();
  });

  it('does nothing without an open form and loaded account', () => {
    store.recordPayout();
    expect(api.recordPayout).not.toHaveBeenCalled();
  });

  it('checks the amount, reference and note before asking', () => {
    const confirm = vi.spyOn(window, 'confirm').mockReturnValue(true);
    store.openRecordForm(balanceFixture());
    store.reference.set('KBANK-123');

    store.amountBaht.set('0');
    store.recordPayout();
    expect(store.error()).toContain('greater than 0');

    store.amountBaht.set('12.345');
    store.recordPayout();
    expect(store.error()).toContain('two decimals');

    store.amountBaht.set('1250.51');
    store.recordPayout();
    expect(store.error()).toContain("more than the seller's available balance");

    store.amountBaht.set('10');
    store.reference.set(' ab ');
    store.recordPayout();
    expect(store.error()).toContain('transfer reference');

    store.reference.set('KBANK-123');
    store.note.set('x'.repeat(501));
    store.recordPayout();
    expect(store.error()).toContain('500 characters');

    expect(confirm).not.toHaveBeenCalled();
    expect(api.recordPayout).not.toHaveBeenCalled();
  });

  it.each([
    ['payout_exceeds_balance', "more than the seller's available balance"],
    ['payout_account_missing', 'has not added a payout account'],
    ['invalid_payout', 'reference 3–100 characters'],
  ])('maps the %s error to a clear message', (code, message) => {
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    api.recordPayout.mockReturnValue(
      failure(code === 'invalid_payout' ? 400 : 409, { error: 'raw', code }),
    );
    store.openRecordForm(balanceFixture());
    store.reference.set('KBANK-123');

    store.recordPayout();

    expect(store.error()).toContain(message);
    expect(store.recording()).toBe(false);
    expect(store.selected()?.seller_id).toBe('seller-1');
    expect(store.accountState()).toBe(code === 'payout_account_missing' ? 'missing' : 'loaded');
  });

  it('falls back to the API message for other failures', () => {
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    api.recordPayout.mockReturnValue(failure(500, { error: 'Database unavailable' }));
    store.openRecordForm(balanceFixture());
    store.reference.set('KBANK-123');

    store.recordPayout();

    expect(store.error()).toBe('Database unavailable');
  });
});

function payoutApi() {
  return {
    payoutBalances: vi.fn((): Observable<PagedData<SellerPayoutBalanceModel>> =>
      of({
        items: [balanceFixture()],
        meta: { page: 1, limit: 50, total: 1, total_pages: 1 },
      }),
    ),
    payouts: vi.fn((): Observable<PagedData<SellerPayoutModel>> =>
      of({
        items: [payoutFixture()],
        meta: { page: 1, limit: 50, total: 1, total_pages: 1 },
      }),
    ),
    sellerPayoutAccount: vi.fn((): Observable<SellerPayoutAccountModel> => of(accountFixture())),
    recordPayout: vi.fn((): Observable<SellerPayoutModel> =>
      of({ ...payoutFixture(), amount_satang: 100025, reference: 'KBANK-123' }),
    ),
  };
}

function failure(status: number, error: unknown): Observable<never> {
  return throwError(() => new HttpErrorResponse({ status, error }));
}

function balanceFixture(): SellerPayoutBalanceModel {
  return {
    seller_id: 'seller-1',
    seller_name: 'Lamp Shop',
    available_satang: 125050,
    pending_satang: 4000,
    has_payout_account: true,
  };
}

function accountFixture(): SellerPayoutAccountModel {
  return {
    bank_name: 'KBank',
    account_name: 'Lamp Shop Co.',
    account_number: '1234567890',
    updated_at: '2026-12-01T00:00:00Z',
  };
}

function payoutFixture(): SellerPayoutModel {
  return {
    id: 'payout-1',
    seller_id: 'seller-1',
    seller_name: 'Lamp Shop',
    amount_satang: 50000,
    reference: 'SCB-777',
    note: 'November',
    created_by_email: 'finance@example.com',
    created_at: '2026-12-02T00:00:00Z',
  };
}
