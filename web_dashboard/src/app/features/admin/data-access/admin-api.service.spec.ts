import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { AdminApiService } from './admin-api.service';

describe('AdminApiService', () => {
  let api: AdminApiService;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    api = TestBed.inject(AdminApiService);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('uses the versioned backend API contract', () => {
    api.stats().subscribe();
    const request = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/stats`,
    );
    expect(request.request.method).toBe('GET');
    request.flush({
      data: { total_users: 0, total_products: 0, total_orders: 0, total_revenue: 0 },
    });
  });

  it('unwraps paginated coupon items', () => {
    let result: unknown;
    api.coupons().subscribe((items) => (result = items));

    const request = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/coupons`,
    );
    expect(request.request.method).toBe('GET');
    request.flush({
      data: {
        items: [
          {
            id: 'coupon-1',
            code: 'SAVE10',
            description: 'Launch offer',
            discount_type: 'percent',
            discount_value: 10,
            max_discount_satang: 10000,
            min_spend_satang: 50000,
            max_uses: 100,
            used_count: 2,
            active: true,
            starts_at: '2026-07-01T00:00:00Z',
            ends_at: '2026-08-01T00:00:00Z',
          },
        ],
        meta: { page: 1, limit: 20, total: 1, total_pages: 1 },
      },
    });

    expect(result).toEqual([expect.objectContaining({ code: 'SAVE10' })]);
  });

  it('sends refund decisions as provider-pending, never completed', () => {
    api.resolveRefund('refund-1', 'approved_pending_provider', 'Evidence checked').subscribe();

    const request = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/refund-requests/refund-1`,
    );
    expect(request.request.method).toBe('PUT');
    expect(request.request.body).toEqual({
      status: 'approved_pending_provider',
      resolution: 'Evidence checked',
    });
    request.flush({ data: null });
  });

  it('requeues only an existing provider refund status lookup', () => {
    api.retryRefundReconciliation('refund-1').subscribe();

    const request = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/refund-requests/refund-1/reconcile`,
    );
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({});
    request.flush({ data: null });
  });

  it('updates coupon lifecycle with PATCH and returns the server state', () => {
    let result: unknown;
    api.updateCouponStatus('coupon-1', 'paused').subscribe((coupon) => (result = coupon));

    const request = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/coupons/coupon-1/status`,
    );
    expect(request.request.method).toBe('PATCH');
    expect(request.request.body).toEqual({ status: 'paused' });
    request.flush({
      data: {
        id: 'coupon-1',
        code: 'SAVE10',
        status: 'paused',
        active: false,
      },
    });

    expect(result).toEqual(expect.objectContaining({ status: 'paused', active: false }));
  });

  it('requests a compact paginated transaction and transport projection', () => {
    api.operationOrders(2, 'shipped', 'paid').subscribe();

    const request = http.expectOne(
      (candidate) =>
        candidate.url.endsWith('/admin/operations/orders') &&
        candidate.params.get('page') === '2' &&
        candidate.params.get('limit') === '20' &&
        candidate.params.get('status') === 'shipped' &&
        candidate.params.get('payment_status') === 'paid',
    );
    expect(request.request.method).toBe('GET');
    request.flush({
      data: {
        items: [],
        meta: { page: 2, limit: 20, total: 21, total_pages: 2 },
      },
    });
  });

  it('loads coupon users with a server-side redemption filter', () => {
    api.couponRedemptions('coupon-1', 'redeemed', 1).subscribe();

    const request = http.expectOne(
      (candidate) =>
        candidate.url.endsWith('/admin/coupons/coupon-1/redemptions') &&
        candidate.params.get('status') === 'redeemed',
    );
    expect(request.request.method).toBe('GET');
    request.flush({
      data: {
        coupon: { id: 'coupon-1', code: 'SAVE10' },
        items: [],
        meta: { page: 1, limit: 20, total: 0, total_pages: 0 },
      },
    });
  });

  it('creates a standard admin without putting the password in the response contract', () => {
    api
      .createAdminAccount({
        name: 'Ops',
        lastname: 'Admin',
        email: 'ops@example.com',
        password: 'StrongPassword123',
      })
      .subscribe();

    const request = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/admin-accounts`,
    );
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({
      name: 'Ops',
      lastname: 'Admin',
      email: 'ops@example.com',
      password: 'StrongPassword123',
    });
    request.flush({
      data: {
        id: 'admin-2',
        name: 'Ops',
        lastname: 'Admin',
        email: 'ops@example.com',
        role: ['admin'],
        banned: false,
      },
    });
  });

  it('searches admin audit by an exact request or trace reference', () => {
    api.auditLogs('trace-123').subscribe();

    const request = http.expectOne(
      (candidate) =>
        candidate.url.endsWith('/admin/audit-logs') &&
        candidate.params.get('limit') === '25' &&
        candidate.params.get('reference') === 'trace-123',
    );
    expect(request.request.method).toBe('GET');
    request.flush({
      data: {
        items: [],
        meta: { page: 1, limit: 25, total: 0, total_pages: 0 },
      },
    });
  });

  it('requests one page of users and products and reads meta', () => {
    const meta = { page: 2, limit: 50, total: 120, total_pages: 3, has_next: true };
    let users: unknown;
    api.users(2).subscribe((value) => (users = value));
    const usersRequest = http.expectOne((request) => request.url.endsWith('/admin/users'));
    expect(usersRequest.request.params.get('page')).toBe('2');
    expect(usersRequest.request.params.get('limit')).toBe('50');
    usersRequest.flush({ data: [{ id: 'user-51' }], meta });
    expect(users).toEqual({ items: [{ id: 'user-51' }], meta });

    let products: unknown;
    api.products(3).subscribe((value) => (products = value));
    const productsRequest = http.expectOne((request) => request.url.endsWith('/admin/products'));
    expect(productsRequest.request.params.get('page')).toBe('3');
    productsRequest.flush({ data: [], meta: { ...meta, page: 3, has_next: false } });
    expect(products).toEqual({ items: [], meta: { ...meta, page: 3, has_next: false } });
  });

  it('lists product questions with search and removes one', () => {
    const meta = { page: 2, limit: 50, total: 51, total_pages: 2 };
    let page: unknown;
    api.questions(2, ' lamp ').subscribe((value) => (page = value));
    const listed = http.expectOne((request) => request.url.endsWith('/admin/questions'));
    expect(listed.request.params.get('page')).toBe('2');
    expect(listed.request.params.get('search')).toBe('lamp');
    listed.flush({ data: [{ id: 'q1', question: 'Dimmable?' }], meta });
    expect(page).toEqual({ items: [{ id: 'q1', question: 'Dimmable?' }], meta });

    api.deleteQuestion('q1').subscribe();
    const removed = http.expectOne((request) => request.url.endsWith('/admin/questions/q1'));
    expect(removed.request.method).toBe('DELETE');
    expect(removed.request.params.get('reason')).toBe('other');
    removed.flush({ data: null });

    api.deleteQuestion('q2', 'spam').subscribe();
    const spam = http.expectOne((request) => request.url.endsWith('/admin/questions/q2'));
    expect(spam.request.params.get('reason')).toBe('spam');
    spam.flush({ data: null });
  });

  it("pages every shop's returns, open ones by default", () => {
    const meta = { page: 2, limit: 50, total: 51, total_pages: 2 };
    let page: unknown;
    api.returns(2, 'closed').subscribe((value) => (page = value));
    const list = http.expectOne((request) => request.url.endsWith('/admin/returns'));
    expect(list.request.method).toBe('GET');
    expect(list.request.params.get('page')).toBe('2');
    expect(list.request.params.get('limit')).toBe('50');
    expect(list.request.params.get('status')).toBe('closed');
    list.flush({ data: [{ id: 'r1' }], meta });
    expect(page).toEqual({ items: [{ id: 'r1' }], meta });

    api.returns().subscribe();
    const open = http.expectOne((request) => request.url.endsWith('/admin/returns'));
    expect(open.request.params.get('status')).toBe('open');
    open.flush({ data: [], meta });
  });

  it('pages the report queue and moderates reported content', () => {
    const meta = { page: 2, limit: 50, total: 51, total_pages: 2 };
    let page: unknown;
    api.reports(2, 'dismissed', 'review').subscribe((value) => (page = value));
    const list = http.expectOne((request) => request.url.endsWith('/admin/reports'));
    expect(list.request.params.get('page')).toBe('2');
    expect(list.request.params.get('status')).toBe('dismissed');
    expect(list.request.params.get('type')).toBe('review');
    list.flush({ data: [{ target_id: 'r1' }], meta });
    expect(page).toEqual({ items: [{ target_id: 'r1' }], meta });

    api.reports().subscribe();
    const all = http.expectOne((request) => request.url.endsWith('/admin/reports'));
    expect(all.request.params.get('status')).toBe('open');
    expect(all.request.params.has('type')).toBe(false);
    all.flush({ data: [], meta });

    api.dismissReports('question', 'q1').subscribe();
    const dismiss = http.expectOne((request) =>
      request.url.endsWith('/admin/reports/question/q1/dismiss'),
    );
    expect(dismiss.request.method).toBe('POST');
    dismiss.flush({ data: null });

    api.deleteReview('r1', 'offensive').subscribe();
    const review = http.expectOne((request) => request.url.endsWith('/admin/reviews/r1'));
    expect(review.request.method).toBe('DELETE');
    expect(review.request.params.get('reason')).toBe('offensive');
    review.flush({ data: null });

    api.deleteReviewPhoto('r1', 'https://cdn/a.jpg', 'personal_info').subscribe();
    const photo = http.expectOne((request) => request.url.endsWith('/admin/reviews/r1/photos'));
    expect(photo.request.method).toBe('DELETE');
    expect(photo.request.params.get('url')).toBe('https://cdn/a.jpg');
    expect(photo.request.params.get('reason')).toBe('personal_info');
    photo.flush({ data: null });

    api.deleteReviewReply('r1', 'spam').subscribe();
    const reply = http.expectOne((request) => request.url.endsWith('/admin/reviews/r1/reply'));
    expect(reply.request.method).toBe('DELETE');
    expect(reply.request.params.get('reason')).toBe('spam');
    reply.flush({ data: null });
  });

  it('lists flash sales by status and cancels one', () => {
    const meta = { page: 1, limit: 50, total: 1, total_pages: 1 };
    let page: unknown;
    api.flashSales(1, 'scheduled').subscribe((value) => (page = value));
    const listed = http.expectOne((request) => request.url.endsWith('/admin/flash-sales'));
    expect(listed.request.params.get('status')).toBe('scheduled');
    expect(listed.request.params.get('page')).toBe('1');
    listed.flush({ data: [{ id: 's1', product_name: 'Kettle' }], meta });
    expect(page).toEqual({ items: [{ id: 's1', product_name: 'Kettle' }], meta });

    api.cancelFlashSale('s1').subscribe();
    const cancelled = http.expectOne((request) =>
      request.url.endsWith('/admin/flash-sales/s1/cancel'),
    );
    expect(cancelled.request.method).toBe('POST');
    cancelled.flush({ data: null });
  });

  it('sends a trimmed admin search only when there is one', () => {
    api.users(1, '  teapot ').subscribe();
    const searched = http.expectOne((request) => request.url.endsWith('/admin/users'));
    expect(searched.request.params.get('search')).toBe('teapot');
    expect(searched.request.params.get('page')).toBe('1');
    searched.flush({ data: [] });

    api.products(2, '   ').subscribe();
    const blank = http.expectOne((request) => request.url.endsWith('/admin/products'));
    expect(blank.request.params.has('search')).toBe(false);
    blank.flush({ data: [] });
  });

  it('sends the user status only when it narrows the list', () => {
    api.users(2, 'tea', 'banned').subscribe();
    const banned = http.expectOne((request) => request.url.endsWith('/admin/users'));
    expect(banned.request.params.get('status')).toBe('banned');
    expect(banned.request.params.get('search')).toBe('tea');
    expect(banned.request.params.get('page')).toBe('2');
    banned.flush({ data: [] });

    api.users(1, '', 'all').subscribe();
    const all = http.expectOne((request) => request.url.endsWith('/admin/users'));
    expect(all.request.params.has('status')).toBe(false);
    all.flush({ data: [] });
  });

  it('loads collection endpoints and applies safe empty fallbacks', () => {
    let users: unknown;
    api.users().subscribe((value) => (users = value));
    http.expectOne((request) => request.url.endsWith('/admin/users')).flush({ data: null });
    expect(users).toEqual({ items: [], meta: { page: 1, limit: 0, total: 0, total_pages: 1 } });

    let products: unknown;
    api.products().subscribe((value) => (products = value));
    http.expectOne((request) => request.url.endsWith('/admin/products')).flush({ data: null });
    expect(products).toEqual({ items: [], meta: { page: 1, limit: 0, total: 0, total_pages: 1 } });

    api.operationsSummary().subscribe();
    http
      .expectOne((request) => request.url.endsWith('/admin/operations/summary'))
      .flush({
        data: { orders: {}, coupons: {}, queues: {}, review_queue: {}, generated_at: '' },
      });

    api.reservationIssues(2).subscribe();
    const reservations = http.expectOne(
      (request) =>
        request.url.endsWith('/admin/operations/reservations') &&
        request.params.get('page') === '2' &&
        request.params.get('limit') === '20',
    );
    expect(reservations.request.method).toBe('GET');
    reservations.flush({
      data: { items: [], meta: { page: 2, limit: 20, total: 0, total_pages: 0 } },
    });

    api.couponPage(3).subscribe();
    const couponPage = http.expectOne(
      (request) => request.url.endsWith('/admin/coupons') && request.params.get('page') === '3',
    );
    couponPage.flush({ data: { items: [], meta: { page: 3 } } });

    let tickets: unknown;
    api.supportTickets().subscribe((value) => (tickets = value));
    http
      .expectOne((request) => request.url.endsWith('/admin/support/tickets'))
      .flush({ data: null });
    expect(tickets).toEqual([]);

    let refunds: unknown;
    api.refundRequests().subscribe((value) => (refunds = value));
    http
      .expectOne((request) => request.url.endsWith('/admin/refund-requests'))
      .flush({ data: null });
    expect(refunds).toEqual([]);
  });

  it('uses the expected methods and bodies for admin mutations', () => {
    api.setBanned('user-1', true).subscribe();
    const ban = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/users/user-1/ban`,
    );
    expect(ban.request.method).toBe('PUT');
    expect(ban.request.body).toEqual({ banned: true });
    ban.flush({});

    api.deleteProduct('product-1').subscribe();
    const deletion = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/products/product-1`,
    );
    expect(deletion.request.method).toBe('DELETE');
    deletion.flush({});

    const draft = {
      code: 'SAVE10',
      description: 'Offer',
      discount_type: 'percent' as const,
      discount_value: 10,
      max_discount_satang: 0,
      min_spend_satang: 0,
      max_uses: 100,
      per_user_limit: 1,
      budget_satang: 0,
      visibility: 'public' as const,
      status: 'active' as const,
      active: true,
      starts_at: '2026-11-01T00:00:00Z',
      ends_at: '2026-12-01T00:00:00Z',
    };
    api.createCoupon(draft).subscribe();
    const coupon = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/coupons`,
    );
    expect(coupon.request.method).toBe('POST');
    expect(coupon.request.body).toEqual(draft);
    coupon.flush({ data: { id: 'coupon-1', ...draft } });

    api.replySupportTicket('ticket-1', 'Reply').subscribe();
    const reply = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/support/tickets/ticket-1/messages`,
    );
    expect(reply.request.method).toBe('POST');
    expect(reply.request.body).toEqual({ message: 'Reply' });
    reply.flush({});

    api.updateSupportTicket('ticket-1', 'resolved', 'normal').subscribe();
    const update = http.expectOne(
      `${window.location.protocol}//${window.location.hostname}:8080/api/v1/admin/support/tickets/ticket-1/status`,
    );
    expect(update.request.method).toBe('PUT');
    expect(update.request.body).toEqual({ status: 'resolved', priority: 'normal' });
    update.flush({});
  });

  it('omits optional query parameters when filters are empty', () => {
    api.operationOrders().subscribe();
    const orders = http.expectOne((request) => request.url.endsWith('/admin/operations/orders'));
    expect(orders.request.params.has('status')).toBe(false);
    expect(orders.request.params.has('payment_status')).toBe(false);
    orders.flush({ data: { items: [], meta: {} } });

    api.couponRedemptions('coupon-1').subscribe();
    const redemptions = http.expectOne((request) =>
      request.url.endsWith('/admin/coupons/coupon-1/redemptions'),
    );
    expect(redemptions.request.params.has('status')).toBe(false);
    redemptions.flush({ data: { coupon: {}, items: [], meta: {} } });

    api.auditLogs('   ').subscribe();
    const audit = http.expectOne((request) => request.url.endsWith('/admin/audit-logs'));
    expect(audit.request.params.has('reference')).toBe(false);
    audit.flush({ data: { items: [], meta: {} } });
  });

  it('loads the sales report for inclusive Bangkok dates', () => {
    let from = '';
    api.salesReport('2026-11-10', '2026-12-09').subscribe((value) => (from = value.from));
    const request = http.expectOne((req) => req.url.endsWith('/api/v1/admin/sales'));
    expect(request.request.method).toBe('GET');
    expect(request.request.params.get('from')).toBe('2026-11-10');
    expect(request.request.params.get('to')).toBe('2026-12-09');
    request.flush({ data: { from: '2026-11-10' } });
    expect(from).toBe('2026-11-10');
  });

  it('pages seller payout balances', () => {
    const meta = { page: 2, limit: 50, total: 51, total_pages: 2 };
    const balance = {
      seller_id: 'seller-1',
      seller_name: 'Lamp Shop',
      available_satang: 125050,
      pending_satang: 4000,
      has_payout_account: true,
    };
    let page: unknown;
    api.payoutBalances(2).subscribe((value) => (page = value));
    const request = http.expectOne((req) => req.url.endsWith('/api/v1/admin/payouts/balances'));
    expect(request.request.method).toBe('GET');
    expect(request.request.params.get('page')).toBe('2');
    expect(request.request.params.get('limit')).toBe('50');
    request.flush({ data: [balance], meta });
    expect(page).toEqual({ items: [balance], meta });
  });

  it('lists payout history for every seller or one seller', () => {
    let page: unknown;
    api.payouts().subscribe((value) => (page = value));
    const all = http.expectOne((req) => req.url.endsWith('/api/v1/admin/payouts'));
    expect(all.request.method).toBe('GET');
    expect(all.request.params.get('page')).toBe('1');
    expect(all.request.params.has('seller_id')).toBe(false);
    all.flush({ data: null });
    expect(page).toEqual({ items: [], meta: { page: 1, limit: 0, total: 0, total_pages: 1 } });

    api.payouts(3, 'seller-1').subscribe();
    const one = http.expectOne((req) => req.url.endsWith('/api/v1/admin/payouts'));
    expect(one.request.params.get('page')).toBe('3');
    expect(one.request.params.get('seller_id')).toBe('seller-1');
    one.flush({ data: [], meta: { page: 3, limit: 50, total: 0, total_pages: 0 } });
  });

  it('records a payout with the transfer reference', () => {
    const draft = {
      seller_id: 'seller-1',
      amount_satang: 125050,
      reference: 'KBANK-123',
      note: 'December',
    };
    let recorded: unknown;
    api.recordPayout(draft).subscribe((value) => (recorded = value));
    const request = http.expectOne((req) => req.url.endsWith('/api/v1/admin/payouts'));
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual(draft);
    request.flush({ data: { id: 'payout-1', ...draft } }, { status: 201, statusText: 'Created' });
    expect(recorded).toEqual({ id: 'payout-1', ...draft });
  });

  it("reads a seller's payout account", () => {
    const account = {
      bank_name: 'KBank',
      account_name: 'Lamp Shop Co.',
      account_number: '1234567890',
      updated_at: '2026-12-01T00:00:00Z',
    };
    let result: unknown;
    api.sellerPayoutAccount('seller-1').subscribe((value) => (result = value));
    const request = http.expectOne((req) =>
      req.url.endsWith('/api/v1/admin/sellers/seller-1/payout-account'),
    );
    expect(request.request.method).toBe('GET');
    request.flush({ data: account });
    expect(result).toEqual(account);
  });
});
