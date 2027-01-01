import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { Observable, of, throwError } from 'rxjs';

import { AdminApiService } from '../data-access/admin-api.service';
import type { AdminSalesReportModel } from '../domain/admin.models';
import { AdminSalesStore } from './admin-sales.store';

describe('AdminSalesStore', () => {
  let api: { salesReport: ReturnType<typeof vi.fn> };
  let store: AdminSalesStore;

  beforeEach(() => {
    api = {
      salesReport: vi.fn((from: string, to: string): Observable<AdminSalesReportModel> =>
        of(salesReport(from, to)),
      ),
    };
    TestBed.configureTestingModule({
      providers: [AdminSalesStore, { provide: AdminApiService, useValue: api }],
    });
    store = TestBed.inject(AdminSalesStore);
    store.now = () => new Date('2026-12-09T18:30:00Z'); // 10 Dec in Bangkok
  });

  afterEach(() => vi.restoreAllMocks());

  it('opens on the last 30 Bangkok days and switches presets', () => {
    store.refresh();
    expect(api.salesReport).toHaveBeenCalledWith('2026-11-11', '2026-12-10');
    expect(store.choice()).toBe(30);
    expect(store.report()?.from).toBe('2026-11-11');
    expect(store.loading()).toBe(false);
    expect(store.today()).toBe('2026-12-10');

    store.selectPreset(7);
    expect(api.salesReport).toHaveBeenLastCalledWith('2026-12-04', '2026-12-10');
    expect(store.customFrom()).toBe('2026-12-04');
    expect(store.customTo()).toBe('2026-12-10');

    store.refresh();
    expect(api.salesReport).toHaveBeenLastCalledWith('2026-12-04', '2026-12-10');
  });

  it('checks a custom range before loading it', () => {
    store.customFrom.set('2026-12-05');
    store.customTo.set('2026-12-01');
    store.applyCustom();
    expect(store.customError()).toContain('on or before');
    expect(api.salesReport).not.toHaveBeenCalled();

    store.customFrom.set('2026-01-01');
    store.applyCustom();
    expect(store.customError()).toBe('');
    expect(store.choice()).toBe('custom');
    expect(api.salesReport).toHaveBeenCalledWith('2026-01-01', '2026-12-01');
  });

  it('shows the API message when loading fails', () => {
    api.salesReport.mockReturnValue(
      throwError(
        () =>
          new HttpErrorResponse({
            status: 400,
            error: { error: 'too long', code: 'invalid_sales_range' },
          }),
      ),
    );
    store.selectPreset(90);
    expect(store.error()).toBe('too long');
    expect(store.loading()).toBe(false);
  });

  it('downloads the daily rows and top lists as UTF-8 CSV files', async () => {
    store.exportDaily(); // nothing loaded yet: nothing to save
    const created = vi.spyOn(URL, 'createObjectURL').mockReturnValue('blob:sales');
    const revoked = vi.spyOn(URL, 'revokeObjectURL').mockImplementation(() => undefined);
    const names: string[] = [];
    const click = vi.spyOn(HTMLAnchorElement.prototype, 'click').mockImplementation(function (
      this: HTMLAnchorElement,
    ) {
      names.push(this.download);
    });
    expect(click).not.toHaveBeenCalled();

    store.selectPreset(7);
    store.exportDaily();
    store.exportTopLists();

    expect(names).toEqual([
      'sales-daily-2026-12-04_2026-12-10.csv',
      'sales-top-2026-12-04_2026-12-10.csv',
    ]);
    const blob = created.mock.calls[0][0] as Blob;
    expect(blob.type).toBe('text/csv;charset=utf-8');
    const bytes = new Uint8Array(await blob.arrayBuffer());
    expect([...bytes.slice(0, 3)]).toEqual([0xef, 0xbb, 0xbf]);
    expect(await blob.text()).toContain('date,gmv_baht');
    await new Promise((resolve) => setTimeout(resolve));
    expect(revoked).toHaveBeenCalledWith('blob:sales');
  });
});

function salesReport(from: string, to: string): AdminSalesReportModel {
  return {
    from,
    to,
    timezone: 'Asia/Bangkok',
    totals: {
      gmv_satang: 0,
      orders: 0,
      units: 0,
      average_order_satang: 0,
      commission_satang: 0,
      refunds_satang: 0,
      refund_count: 0,
      cancelled_orders: 0,
      units_returned: 0,
    },
    daily: [],
    top_sellers: [],
    top_products: [],
    shop_returns: [],
    cancel_reasons: [],
    points: {
      earned: 0,
      taken_back: 0,
      spent: 0,
      given_back: 0,
      expired: 0,
      outstanding: 0,
      owed: 0,
    },
    commission: { sales_satang: 0, reversals_satang: 0, net_satang: 0 },
  };
}
