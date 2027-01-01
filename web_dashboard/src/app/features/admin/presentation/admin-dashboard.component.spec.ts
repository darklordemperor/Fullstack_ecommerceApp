import { ComponentFixture, TestBed } from '@angular/core/testing';
import { of } from 'rxjs';

import { AdminApiService } from '../data-access/admin-api.service';
import { AdminDashboardComponent } from './admin-dashboard.component';

describe('AdminDashboardComponent', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [AdminDashboardComponent],
      providers: [
        {
          provide: AdminApiService,
          useValue: emptyDashboardApi(),
        },
      ],
    }).compileComponents();
  });

  it('composes one focused tab at a time', async () => {
    const fixture = TestBed.createComponent(AdminDashboardComponent);
    fixture.componentRef.setInput('admin', adminUser());
    await shown(fixture);

    expect(fixture.nativeElement.querySelector('app-admin-users-tab')).toBeTruthy();
    expect(fixture.nativeElement.querySelector('app-admin-products-tab')).toBeNull();

    fixture.componentInstance.show('products');
    await shown(fixture);

    expect(fixture.nativeElement.querySelector('app-admin-users-tab')).toBeNull();
    expect(fixture.nativeElement.querySelector('app-admin-products-tab')).toBeTruthy();

    fixture.componentInstance.show('operations');
    fixture.componentInstance.store.reservationIssues.set([
      {
        id: 'reservation-1',
        checkout_id: 'checkout-1',
        user_id: 'user-1',
        seller_id: 'seller-1',
        product_id: 'product-1',
        product_name: 'Limited keyboard',
        quantity: 1,
        status: 'reserved',
        payment_status: 'pending',
        issue: 'stuck',
        overdue_seconds: 600,
        expires_at: '2026-11-05T00:00:00Z',
        created_at: '2026-11-05T00:00:00Z',
        updated_at: '2026-11-05T00:00:00Z',
      },
    ]);
    await shown(fixture);

    expect(fixture.nativeElement.querySelector('app-admin-monitoring-panel')).toBeTruthy();
    expect(fixture.nativeElement.querySelector('app-admin-coupons-panel')).toBeTruthy();
    expect(fixture.nativeElement.querySelector('app-admin-support-panel')).toBeTruthy();
    expect(fixture.nativeElement.querySelector('app-admin-refunds-panel')).toBeTruthy();
    expect(fixture.nativeElement.querySelector('app-admin-payouts-panel')).toBeTruthy();
    expect(fixture.nativeElement.querySelector('app-admin-reports-panel')).toBeTruthy();
    expect(fixture.nativeElement.textContent).toContain('Limited keyboard');
    expect(fixture.nativeElement.textContent).toContain('10m');
  });

  it('opens the sales tab from the navigation', async () => {
    const fixture = TestBed.createComponent(AdminDashboardComponent);
    fixture.componentRef.setInput('admin', adminUser());
    await shown(fixture);

    const salesButtons = [...fixture.nativeElement.querySelectorAll('button')].filter(
      (button: HTMLButtonElement) => button.textContent?.trim() === 'Sales',
    ) as HTMLButtonElement[];
    expect(salesButtons).toHaveLength(2); // sidebar and mobile navigation
    salesButtons[1].click();
    await shown(fixture);

    expect(fixture.componentInstance.activeTab()).toBe('sales');
    expect(salesButtons[1].getAttribute('aria-current')).toBe('page');
    expect(fixture.nativeElement.querySelector('app-admin-sales-tab')).toBeTruthy();
    expect(fixture.nativeElement.textContent).toContain('Sales dashboard');
  });

  it('labels the orders tab paging and empty state in plain words', async () => {
    const fixture = TestBed.createComponent(AdminDashboardComponent);
    fixture.componentRef.setInput('admin', adminUser());
    fixture.componentInstance.show('orders');
    await shown(fixture);

    const text = fixture.nativeElement.textContent.replace(/\s+/g, ' ');
    expect(text).toContain('No orders match these filters.');
    expect(text).toContain('Page 1 of 1 · 0 orders');
    expect(text).not.toContain('store.orders');

    fixture.componentInstance.show('operations');
    await shown(fixture);
    const operationsText = fixture.nativeElement.textContent.replace(/\s+/g, ' ');
    expect(operationsText).toContain('No coupons created.');
    expect(operationsText).not.toContain('store.coupons');
  });

  it('moderates product questions from the operations tab', async () => {
    const fixture = TestBed.createComponent(AdminDashboardComponent);
    fixture.componentRef.setInput('admin', adminUser());
    fixture.componentInstance.show('operations');
    await shown(fixture);

    const panel = fixture.nativeElement.querySelector(
      '[aria-labelledby="product-questions-title"]',
    );
    expect(panel.textContent).toContain('Desk Lamp');
    expect(panel.textContent).toContain('Is the lamp dimmable?');
    expect(panel.textContent).toContain('Not answered yet');

    const api = TestBed.inject(AdminApiService);
    const deleted = vi.spyOn(api, 'deleteQuestion');
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    const remove = [...panel.querySelectorAll('button')].find(
      (button) => (button as HTMLButtonElement).textContent?.trim() === 'Remove',
    ) as HTMLButtonElement;
    remove.click();
    expect(deleted).toHaveBeenCalledWith('q1', 'other');
  });

  it('lists and cancels flash sales from the operations tab', async () => {
    const fixture = TestBed.createComponent(AdminDashboardComponent);
    fixture.componentRef.setInput('admin', adminUser());
    fixture.componentInstance.show('operations');
    await shown(fixture);

    const panel = fixture.nativeElement.querySelector('[aria-labelledby="flash-sales-title"]');
    expect(panel.textContent).toContain('Running Sneakers');
    expect(panel.textContent).toContain('Running');
    expect(panel.textContent).toContain('3 of 30 sold');

    const api = TestBed.inject(AdminApiService);
    const listed = vi.spyOn(api, 'flashSales');
    const select = panel.querySelector('select') as HTMLSelectElement;
    select.value = 'ended';
    select.dispatchEvent(new Event('change'));
    expect(listed).toHaveBeenCalledWith(1, 'ended');

    const cancelled = vi.spyOn(api, 'cancelFlashSale');
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    const cancel = [...panel.querySelectorAll('button')].find(
      (button) => (button as HTMLButtonElement).textContent?.trim() === 'Cancel sale',
    ) as HTMLButtonElement;
    cancel.click();
    expect(cancelled).toHaveBeenCalledWith('s1');
  });

  it('emits logout and clears dashboard state', async () => {
    const fixture = TestBed.createComponent(AdminDashboardComponent);
    fixture.componentRef.setInput('admin', adminUser());
    let emitted = false;
    fixture.componentInstance.logoutRequested.subscribe(() => (emitted = true));
    fixture.componentInstance.store.search.set('query');

    fixture.componentInstance.logout();

    expect(emitted).toBe(true);
    expect(fixture.componentInstance.store.search()).toBe('');
    expect(fixture.componentInstance.activeTab()).toBe('users');
  });

  it('shows provider recovery without offering a second refund', async () => {
    const fixture = TestBed.createComponent(AdminDashboardComponent);
    fixture.componentRef.setInput('admin', adminUser());
    fixture.componentInstance.show('operations');
    fixture.componentInstance.store.refundRequests.set([
      {
        id: 'refund-1',
        order_id: 'order-1',
        reason: 'The delivered item was damaged.',
        status: 'approved_pending_provider',
        risk_score: 10,
        risk_signals: [],
        amount_satang: 19900,
        currency: 'thb',
        payment_provider: 'stripe',
        payment_reference: 'pi_paid_42',
        provider_refund_id: 're_pending_42',
        provider_status: 'pending',
        next_reconcile_at: '2026-11-07T10:00:00Z',
        created_at: '2026-11-07T09:00:00Z',
        updated_at: '2026-11-07T09:30:00Z',
      },
    ]);

    await shown(fixture);

    expect(fixture.nativeElement.textContent).toContain('Recheck existing provider refund');
    expect(fixture.nativeElement.textContent).toContain('It never issues a second payment refund');
    expect(fixture.nativeElement.textContent).not.toContain('Approve for provider');
  });
});

function emptyDashboardApi(): Partial<AdminApiService> {
  const meta = { page: 1, limit: 20, total: 0, total_pages: 0 };
  return {
    users: () => of({ items: [], meta: { page: 1, limit: 50, total: 0, total_pages: 0 } }),
    products: () => of({ items: [], meta: { page: 1, limit: 50, total: 0, total_pages: 0 } }),
    couponPage: () => of({ items: [], meta }),
    supportTickets: () => of([]),
    refundRequests: () => of([]),
    operationsSummary: () =>
      of({
        orders: {
          total: 0,
          paid_gmv_satang: 0,
          discount_satang: 0,
          awaiting_payment: 0,
          awaiting_shipment: 0,
          statuses: {},
          payment_statuses: {},
        },
        coupons: {
          total: 0,
          active: 0,
          platform: 0,
          seller: 0,
          redeemed_uses: 0,
          reserved_uses: 0,
          budget_satang: 0,
          redeemed_budget_satang: 0,
          reserved_budget_satang: 0,
        },
        queues: { notification_outbox: {} },
        review_queue: { open_support_tickets: 0, urgent_tickets: 0, pending_refunds: 0 },
        generated_at: '',
      }),
    operationOrders: () => of({ items: [], meta }),
    outboxEvents: () => of({ items: [], meta }),
    questions: () =>
      of({
        items: [
          {
            id: 'q1',
            product_id: 'p1',
            product_name: 'Desk Lamp',
            customer_name: 'Ada',
            question: 'Is the lamp dimmable?',
            created_at: '2026-12-06T00:00:00Z',
          },
        ],
        meta: { ...meta, total: 1, total_pages: 1 },
      }),
    deleteQuestion: () => of({ data: null }),
    reports: () => of({ items: [], meta }),
    twoFactor: () => of({ enabled: false, recovery_codes_left: 0 }),
    returns: () => of({ items: [], meta }),
    flashSales: () =>
      of({
        items: [
          {
            id: 's1',
            seller_id: 'u2',
            product_id: 'p2',
            product_name: 'Running Sneakers',
            discount_percent: 20,
            quantity_limit: 30,
            remaining_units: 27,
            per_customer_limit: 2,
            starts_at: '2026-12-06T00:00:00Z',
            ends_at: '2026-12-13T00:00:00Z',
            status: 'active',
          },
        ],
        meta: { ...meta, total: 1, total_pages: 1 },
      }),
    cancelFlashSale: () => of({ data: null }),
    homeBanners: () => of({ version: 0, items: [] }),
    productCategories: () => of({ version: 0, items: [] }),
    payoutBalances: () => of({ items: [], meta }),
    payouts: () => of({ items: [], meta }),
    auditLogs: () => of({ items: [], meta }),
    reservationIssues: () => of({ items: [], meta }),
    salesReport: (from: string, to: string) =>
      of({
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
      }),
  };
}

function adminUser() {
  return {
    id: 'admin-1',
    name: 'Admin',
    lastname: 'User',
    age: 30,
    email: 'admin@example.com',
    role: ['admin', 'admin_manager'],
    banned: false,
  };
}

/** Renders [fixture] together with the tab whose code loads when it opens. */
async function shown(fixture: ComponentFixture<AdminDashboardComponent>): Promise<void> {
  fixture.detectChanges();
  await fixture.whenStable();
  fixture.detectChanges();
}
