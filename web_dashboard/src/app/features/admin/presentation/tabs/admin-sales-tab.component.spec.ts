import { HttpErrorResponse } from '@angular/common/http';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';

import { AdminApiService } from '../../data-access/admin-api.service';
import type { AdminSalesReportModel } from '../../domain/admin.models';
import {
  AdminSalesTabComponent,
  formatCompactBaht,
  seriesSummary,
} from './admin-sales-tab.component';

describe('AdminSalesTabComponent', () => {
  let api: { salesReport: ReturnType<typeof vi.fn> };
  let fixture: ComponentFixture<AdminSalesTabComponent>;

  beforeEach(async () => {
    api = { salesReport: vi.fn(() => of(salesReport())) };
    await TestBed.configureTestingModule({
      imports: [AdminSalesTabComponent],
      providers: [{ provide: AdminApiService, useValue: api }],
    }).compileComponents();
    fixture = TestBed.createComponent(AdminSalesTabComponent);
    fixture.detectChanges();
  });

  afterEach(() => vi.restoreAllMocks());

  const root = (): HTMLElement => fixture.nativeElement as HTMLElement;
  const text = (): string => root().textContent?.replace(/\s+/g, ' ') ?? '';
  const button = (label: string): HTMLButtonElement =>
    [...root().querySelectorAll('button')].find(
      (item) => item.textContent?.trim() === label,
    ) as HTMLButtonElement;

  it('shows totals, both charts with text summaries, the day table and top lists', () => {
    expect(api.salesReport).toHaveBeenCalledTimes(1);
    expect(text()).toContain('Showing 1 Dec 2026 – 3 Dec 2026 (3 days, Asia/Bangkok)');
    expect(text()).toContain('3,350'); // GMV card, whole baht
    expect(text()).toContain('฿837.50 average');
    expect(text()).toContain('฿50.00 earned');
    expect(text()).toContain('1 completed refund');
    expect(text()).toContain('orders closed before payment');

    const charts = root().querySelectorAll('svg[role="img"]');
    expect(charts).toHaveLength(2);
    expect(charts[0].getAttribute('aria-describedby')).toBe('sales-gmv-summary');
    expect(root().querySelector('#sales-gmv-summary')?.textContent).toContain(
      'the highest day was 2 Dec 2026 with ฿2,300.00',
    );
    expect(charts[0].querySelectorAll('rect.fill-brand')).toHaveLength(3);
    expect(charts[1].querySelectorAll('rect.fill-mint')).toHaveLength(3);
    expect(charts[0].querySelector('rect title')?.textContent).toContain('1 Dec 2026: ฿1,000.00');

    expect(root().querySelectorAll('details tbody tr')).toHaveLength(3);
    expect(text()).toContain('Chair Shop');
    expect(text()).toContain('Lamp');
    expect(text()).toContain('before order discounts');

    const returns = root().querySelector('[aria-labelledby="sales-shop-returns"]');
    const rows = returns?.querySelectorAll('tbody tr') ?? [];
    expect(rows).toHaveLength(1);
    expect(rows[0].textContent).toContain('Chair Shop');
    expect(rows[0].textContent).toContain('7.5%');
    expect(text()).toContain('3 returned');
  });

  it('switches presets and validates the custom range', () => {
    const presetButton = button('7 days');
    presetButton.click();
    fixture.detectChanges();
    expect(api.salesReport).toHaveBeenCalledTimes(2);
    expect(presetButton.getAttribute('aria-pressed')).toBe('true');
    expect(button('30 days').getAttribute('aria-pressed')).toBe('false');

    const from = root().querySelector('input[name="from"]') as HTMLInputElement;
    const to = root().querySelector('input[name="to"]') as HTMLInputElement;
    from.value = '2026-12-09';
    from.dispatchEvent(new Event('input'));
    to.value = '2026-12-01';
    to.dispatchEvent(new Event('input'));
    button('Apply range').click();
    fixture.detectChanges();
    expect(root().querySelector('[role="alert"]')?.textContent).toContain('on or before');
    expect(api.salesReport).toHaveBeenCalledTimes(2);

    from.value = '2026-11-01';
    from.dispatchEvent(new Event('input'));
    button('Apply range').click();
    fixture.detectChanges();
    expect(api.salesReport).toHaveBeenLastCalledWith('2026-11-01', '2026-12-01');
    expect(button('Apply range').getAttribute('aria-pressed')).toBe('true');
  });

  it('exports CSV from the buttons', () => {
    const daily = vi.spyOn(fixture.componentInstance.store, 'exportDaily').mockReturnValue();
    const top = vi.spyOn(fixture.componentInstance.store, 'exportTopLists').mockReturnValue();
    const returns = vi
      .spyOn(fixture.componentInstance.store, 'exportShopReturns')
      .mockReturnValue();
    button('Export daily CSV').click();
    button('Export top lists CSV').click();
    button('Export returns CSV').click();
    expect(daily).toHaveBeenCalled();
    expect(top).toHaveBeenCalled();
    expect(returns).toHaveBeenCalled();
  });

  it('says why orders were cancelled', () => {
    expect(text()).toContain('Not paid in time');
    expect(text()).toContain('No reason given');
  });

  it('shows what loyalty points did and what they still cost', () => {
    const points = root().querySelector('[aria-labelledby="sales-points"]');
    const rows = [...(points?.querySelectorAll('tbody tr') ?? [])].map((row) =>
      row.textContent?.replace(/\s+/g, ' ').trim(),
    );
    expect(rows[0]).toContain('1,200');
    expect(rows).toHaveLength(5);
    expect(points?.textContent?.replace(/\s+/g, ' ')).toContain(
      'Customers can spend 4,300 points now (฿4,300.00)',
    );
    expect(points?.textContent).toContain('owe 4');
  });

  it('shows empty lists and API errors in plain words', () => {
    api.salesReport.mockReturnValue(
      of({
        ...salesReport(),
        top_sellers: [],
        top_products: [],
        shop_returns: [],
        cancel_reasons: [],
      }),
    );
    button('Reload').click();
    fixture.detectChanges();
    expect(text()).toContain('No paid orders in this range.');
    expect(text()).toContain('No returns from orders paid in this range.');
    expect(text()).toContain('No orders were cancelled in this range.');

    api.salesReport.mockReturnValue(
      throwError(() => new HttpErrorResponse({ status: 500, error: { error: 'boom' } })),
    );
    button('Reload').click();
    fixture.detectChanges();
    expect(text()).toContain('boom');
  });
});

describe('sales tab helpers', () => {
  it('formats compact axis labels and series summaries', () => {
    expect(formatCompactBaht(1_250_000)).toBe('฿12.5K');
    expect(formatCompactBaht(0)).toBe('฿0');
    expect(seriesSummary('GMV', [], String)).toBe('No GMV data.');
    expect(
      seriesSummary(
        'orders',
        [
          { label: '2026-12-01', value: 0 },
          { label: '2026-12-02', value: 0 },
        ],
        String,
      ),
    ).toBe('No orders from 1 Dec 2026 to 2 Dec 2026.');
  });
});

function salesReport(): AdminSalesReportModel {
  const day = (date: string, gmv: number, orders: number) => ({
    date,
    gmv_satang: gmv,
    orders,
    units: orders,
    commission_satang: 0,
    refunds_satang: 0,
    refund_count: 0,
    cancelled_orders: 0,
  });
  return {
    from: '2026-12-01',
    to: '2026-12-03',
    timezone: 'Asia/Bangkok',
    totals: {
      gmv_satang: 335_000,
      orders: 4,
      units: 7,
      average_order_satang: 83_750,
      commission_satang: 5_000,
      refunds_satang: 200_000,
      refund_count: 1,
      cancelled_orders: 2,
      units_returned: 3,
    },
    daily: [
      day('2026-12-01', 100_000, 1),
      day('2026-12-02', 230_000, 2),
      day('2026-12-03', 5_000, 1),
    ],
    top_sellers: [
      { seller_id: 's2', seller_name: 'Chair Shop', gmv_satang: 205_000, orders: 2, units: 2 },
    ],
    top_products: [
      {
        product_id: 'p1',
        name: 'Lamp',
        seller_name: 'Lamp Shop',
        sales_satang: 130_000,
        units: 5,
        orders: 2,
      },
    ],
    shop_returns: [
      {
        seller_id: 'chair',
        seller_name: 'Chair Shop',
        units_sold: 40,
        units_returned: 3,
        return_rate_bps: 750,
      },
    ],
    cancel_reasons: [
      { reason: 'expired', orders: 4 },
      { reason: 'not_given', orders: 1 },
    ],
    points: {
      earned: 1_200,
      taken_back: 15,
      spent: 300,
      given_back: 20,
      expired: 7,
      outstanding: 4_300,
      owed: 4,
    },
    commission: { sales_satang: 5_000, reversals_satang: 0, net_satang: 5_000 },
  };
}
