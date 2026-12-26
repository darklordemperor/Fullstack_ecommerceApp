import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { Observable, of, throwError } from 'rxjs';

import type { UserModel } from '../../../shared/domain/user.model';
import { AdminApiService } from '../data-access/admin-api.service';
import type {
  AdminAuditLogModel,
  AdminOperationsSummary,
  AdminOrderModel,
  AdminStockReservationModel,
  CouponModel,
  PageMeta,
  ProductModel,
  RefundRequestModel,
  SupportTicketModel,
} from '../domain/admin.models';
import { ADMIN_SEARCH_DEBOUNCE_MS, AdminDashboardStore } from './admin-dashboard.store';

describe('AdminDashboardStore', () => {
  let responses: DashboardResponses;

  beforeEach(() => {
    responses = defaultResponses();
    TestBed.configureTestingModule({
      providers: [
        AdminDashboardStore,
        {
          provide: AdminApiService,
          useValue: dashboardApi(() => responses),
        },
      ],
    });
  });

  it('loads dashboard sections into signal state', () => {
    const store = TestBed.inject(AdminDashboardStore);

    store.openTab('operations');
    store.loadDashboard();

    expect(store.loading()).toBe(false);
    expect(store.users()).toHaveLength(1);
    expect(store.products()).toHaveLength(1);
    expect(store.stats()).toEqual({
      total_users: 1,
      total_products: 1,
      total_orders: 7,
      total_revenue: 1234.56,
    });
    expect(store.reservationIssues()[0]?.issue).toBe('stuck');
  });

  it('reads the lists of a tab once it opens, and again with the dashboard', () => {
    const api = TestBed.inject(AdminApiService);
    const orders = vi.spyOn(api, 'operationOrders');
    const refunds = vi.spyOn(api, 'refundRequests');
    const store = TestBed.inject(AdminDashboardStore);

    store.loadDashboard();
    expect(orders).not.toHaveBeenCalled();
    expect(refunds).not.toHaveBeenCalled();

    store.openTab('orders');
    store.openTab('orders');
    expect(orders).toHaveBeenCalledTimes(1);
    expect(refunds).not.toHaveBeenCalled();
    expect(store.loading()).toBe(false);

    store.loadDashboard();
    expect(orders).toHaveBeenCalledTimes(2);
    expect(refunds).not.toHaveBeenCalled();
  });

  it('totals users and products from meta and pages through them', () => {
    responses = {
      ...responses,
      users: of({
        items: [userFixture('user-1')],
        meta: { page: 1, limit: 50, total: 120, total_pages: 3, has_next: true },
      }),
      products: of({
        items: [],
        meta: { page: 1, limit: 50, total: 75, total_pages: 2, has_next: true },
      }),
    };
    const store = TestBed.inject(AdminDashboardStore);

    store.loadDashboard();
    expect(store.stats().total_users).toBe(120);
    expect(store.stats().total_products).toBe(75);
    expect(store.userMeta().total_pages).toBe(3);

    responses = {
      ...responses,
      users: of({
        items: [userFixture('user-51')],
        meta: { page: 2, limit: 50, total: 120, total_pages: 3, has_next: true },
      }),
    };
    store.loadUsers(2);
    expect(store.users().map((user) => user.id)).toEqual(['user-51']);
    expect(store.userMeta().page).toBe(2);
    expect(store.actionLoading()).toBe('');

    responses = {
      ...responses,
      products: throwError(() => new HttpErrorResponse({ status: 503 })),
    };
    store.loadProducts(2);
    expect(store.error()).toContain('Unable to load products');
    expect(store.productMeta().page).toBe(1);
    expect(store.actionLoading()).toBe('');
  });

  it('searches users and products on the server once typing pauses', () => {
    vi.useFakeTimers();
    try {
      const api = TestBed.inject(AdminApiService);
      const users = vi.spyOn(api, 'users');
      const products = vi.spyOn(api, 'products');
      const store = TestBed.inject(AdminDashboardStore);
      store.loadDashboard();
      expect(store.stats().total_users).toBe(1);
      users.mockClear();
      products.mockClear();

      store.setSearch('Tea');
      vi.advanceTimersByTime(100);
      store.setSearch('Teapot ');
      vi.advanceTimersByTime(ADMIN_SEARCH_DEBOUNCE_MS - 1);
      expect(users).not.toHaveBeenCalled();
      responses = {
        ...responses,
        users: of({ items: [], meta: { page: 1, limit: 50, total: 0, total_pages: 0 } }),
      };
      vi.advanceTimersByTime(1);
      expect(users).toHaveBeenCalledTimes(1);
      expect(users).toHaveBeenCalledWith(1, 'Teapot', 'all');
      expect(products).toHaveBeenCalledWith(1, 'Teapot');
      expect(store.appliedSearch()).toBe('Teapot');
      expect(store.users()).toEqual([]);

      store.loadUsers(2);
      expect(users).toHaveBeenLastCalledWith(2, 'Teapot', 'all');
      // Totals of a searched page count matches, so the KPIs keep the full count.
      store.loadDashboard();
      expect(store.stats().total_users).toBe(1);

      users.mockClear();
      store.applySearch(' Teapot');
      expect(users).not.toHaveBeenCalled();
      store.applySearch('');
      expect(users).toHaveBeenCalledWith(1, '', 'all');
    } finally {
      vi.useRealTimers();
    }
  });

  it('filters users by status on the server from page 1', () => {
    const api = TestBed.inject(AdminApiService);
    const users = vi.spyOn(api, 'users');
    const store = TestBed.inject(AdminDashboardStore);
    store.loadDashboard();
    expect(store.stats().total_users).toBe(1);
    users.mockClear();

    responses = {
      ...responses,
      users: of({ items: [], meta: { page: 1, limit: 50, total: 0, total_pages: 0 } }),
    };
    store.setUserFilter('banned');
    expect(users).toHaveBeenCalledWith(1, '', 'banned');
    expect(store.userFilter()).toBe('banned');
    expect(store.users()).toEqual([]);

    store.loadUsers(2);
    expect(users).toHaveBeenLastCalledWith(2, '', 'banned');
    // A narrowed page counts matches, so the KPI keeps the full total.
    store.loadDashboard();
    expect(store.stats().total_users).toBe(1);

    users.mockClear();
    store.setUserFilter('banned');
    expect(users).not.toHaveBeenCalled();
  });

  it('keeps successful sections when one request fails', () => {
    responses = {
      ...responses,
      users: throwError(() => new HttpErrorResponse({ status: 503 })),
    };
    const store = TestBed.inject(AdminDashboardStore);

    store.loadDashboard();

    expect(store.users()).toEqual([]);
    expect(store.products()).toHaveLength(1);
    expect(store.sectionErrors()['Users']).toContain('Users could not be loaded');
  });

  it('resets transient dashboard state on logout', () => {
    const store = TestBed.inject(AdminDashboardStore);
    store.loadDashboard();
    store.search.set('buyer');

    store.reset();

    expect(store.users()).toEqual([]);
    expect(store.products()).toEqual([]);
    expect(store.search()).toBe('');
    expect(store.error()).toBe('');
  });

  it('executes dashboard mutations and pagination workflows', () => {
    const store = TestBed.inject(AdminDashboardStore);
    store.loadDashboard();

    store.setUserBanned(store.users()[0], true);
    vi.spyOn(window, 'confirm').mockReturnValue(true);
    store.deleteProduct(store.products()[0]);

    store.couponCode.set(' save10 ');
    store.couponDescription.set(' Launch offer ');
    store.createCoupon();
    expect(store.coupons()[0]?.code).toBe('SAVE10');

    store.loadCoupons(2);
    store.orderStatus.set('shipped');
    store.paymentStatus.set('paid');
    store.loadOrders(2);
    store.loadReservationIssues(1);

    const coupon = store.coupons()[0];
    store.viewCouponUsage(coupon);
    expect(store.selectedCoupon()?.id).toBe(coupon.id);
    store.redemptionStatus.set('redeemed');
    store.viewCouponUsage(coupon, 2);
    store.closeCouponUsage();
    expect(store.selectedCoupon()).toBeNull();

    store.newAdminName.set('Ops');
    store.newAdminLastname.set('Admin');
    store.newAdminEmail.set('OPS@EXAMPLE.COM');
    store.newAdminPassword.set('StrongPassword123');
    store.createAdminAccount();

    store.auditReference.set('trace-123');
    store.loadAuditLogs();
    store.updateCouponStatus(coupon, 'paused');
    store.replySupportTicket(responses.supportTicket, 'Reply');
    store.updateSupportTicket(responses.supportTicket, 'resolved', 'normal');
    store.resolveRefund(responses.refund, 'rejected', 'Evidence reviewed');

    responses.refund.status = 'approved_pending_provider';
    responses.refund.provider_refund_id = 're_test_42';
    store.retryRefundReconciliation(responses.refund);

    expect(store.actionLoading()).toBe('');
    expect(store.error()).toBe('');
  });

  it('changes another admin access and updates the row', () => {
    const admin: UserModel = { ...userFixture('admin-2'), role: ['admin'] };
    responses = { ...responses, users: of({ items: [admin], meta: emptyMeta() }) };
    const store = TestBed.inject(AdminDashboardStore);
    store.loadDashboard();

    store.openAdminAccess(admin);
    expect(store.accessLevel()).toBe('admin');
    store.accessLevel.set('none');
    store.accessReason.set('short');
    store.changeAdminAccess();
    expect(store.accessError()).toContain('reason of 10-500');
    expect(store.accessTarget()).not.toBeNull();

    store.accessReason.set('Left the support team');
    store.accessPassword.set('ManagerPassword123');
    store.changeAdminAccess();
    expect(store.accessTarget()).toBeNull();
    expect(store.accessPassword()).toBe('');
    expect(store.users()[0]?.role).toEqual(['customer']);
  });

  it('reconciles a stuck reservation and replays a dead letter', () => {
    const store = TestBed.inject(AdminDashboardStore);
    store.openTab('operations');
    const reservation = store.reservationIssues()[0];
    expect(reservation).toBeDefined();

    store.reconcileReservation(reservation!);
    expect(store.reconcileOutcomes()[reservation!.checkout_id]).toBe('released');

    store.loadDeadLetters();
    expect(store.deadLetters()).toHaveLength(1);
    expect(store.deadLetterMeta().total).toBe(1);
    store.replayOutboxEvent(store.deadLetters()[0]!);
    expect(store.deadLetters()).toHaveLength(0);
    expect(store.deadLetterMeta().total).toBe(0);
    expect(store.actionLoading()).toBe('');
    expect(store.error()).toBe('');
  });

  it('keeps the access dialog open with the API error', () => {
    responses = { ...responses, actionFailure: true };
    const store = TestBed.inject(AdminDashboardStore);
    store.openAdminAccess({ ...userFixture('admin-2'), role: ['admin', 'admin_manager'] });
    expect(store.accessLevel()).toBe('admin_manager');
    store.accessReason.set('Quarterly access review');
    store.accessPassword.set('wrong');
    store.changeAdminAccess();
    expect(store.accessError()).toBe('current password is incorrect');
    expect(store.accessTarget()).not.toBeNull();
    expect(store.actionLoading()).toBe('');
  });

  it('validates action drafts before calling the API', () => {
    const store = TestBed.inject(AdminDashboardStore);
    store.createCoupon();
    expect(store.error()).toContain('Check coupon value');

    store.error.set('');
    store.createAdminAccount();
    expect(store.error()).toContain('12+ character password');

    store.error.set('');
    store.resolveRefund(responses.refund, 'rejected', '  ');
    expect(store.error()).toContain('resolution note');

    store.error.set('');
    store.replySupportTicket(responses.supportTicket, '  ');
    expect(store.actionLoading()).toBe('');
  });

  it('surfaces mutation failures and releases the action state', () => {
    responses.actionFailure = true;
    const store = TestBed.inject(AdminDashboardStore);
    store.loadDashboard();

    store.setUserBanned(store.users()[0], true);

    expect(store.error()).toContain('Unable to update user');
    expect(store.actionLoading()).toBe('');
  });
});

function onePage<T>(items: T[]): { items: T[]; meta: PageMeta } {
  return { items, meta: { page: 1, limit: 50, total: items.length, total_pages: 1 } };
}

interface DashboardResponses {
  users: Observable<{ items: UserModel[]; meta: PageMeta }>;
  products: Observable<{ items: ProductModel[]; meta: PageMeta }>;
  couponPage: Observable<{ items: CouponModel[]; meta: PageMeta }>;
  supportTickets: Observable<SupportTicketModel[]>;
  refundRequests: Observable<RefundRequestModel[]>;
  operations: Observable<AdminOperationsSummary>;
  orderPage: Observable<{ items: AdminOrderModel[]; meta: PageMeta }>;
  auditPage: Observable<{ items: AdminAuditLogModel[]; meta: PageMeta }>;
  reservationPage: Observable<{ items: AdminStockReservationModel[]; meta: PageMeta }>;
  supportTicket: SupportTicketModel;
  refund: RefundRequestModel;
  actionFailure?: boolean;
}

function dashboardApi(read: () => DashboardResponses): Partial<AdminApiService> {
  return {
    users: () => read().users,
    products: () => read().products,
    couponPage: () => read().couponPage,
    supportTickets: () => read().supportTickets,
    refundRequests: () => read().refundRequests,
    operationsSummary: () => read().operations,
    operationOrders: () => read().orderPage,
    auditLogs: () => read().auditPage,
    reservationIssues: () => read().reservationPage,
    setBanned: () =>
      read().actionFailure ? throwError(() => new HttpErrorResponse({ status: 500 })) : of(null),
    deleteProduct: () => of(null),
    createCoupon: (draft) => of({ ...couponFixture(), ...draft, code: draft.code }),
    updateCouponStatus: (_id, status) =>
      of({ ...couponFixture(), status, active: status === 'active' || status === 'scheduled' }),
    couponRedemptions: () => of({ coupon: couponFixture(), items: [], meta: emptyMeta() }),
    createAdminAccount: (draft) =>
      of({
        id: 'admin-2',
        name: draft.name,
        lastname: draft.lastname,
        age: 0,
        email: draft.email,
        role: ['admin'],
        banned: false,
      }),
    reconcileReservation: (checkoutId) =>
      of({ checkout_id: checkoutId, outcome: 'released' as const }),
    outboxEvents: () =>
      of({
        items: [
          {
            id: 'event-1',
            event_key: 'product-created:1',
            seller_id: 'seller-1',
            type: 'follower_new_product',
            status: 'dead' as const,
            attempts: 10,
            last_error: 'timeout',
            created_at: '2026-12-10T00:00:00Z',
            updated_at: '2026-12-10T00:00:00Z',
          },
        ],
        meta: { ...emptyMeta(), total: 1, total_pages: 1 },
      }),
    replayOutboxEvent: () => of(null),
    changeAdminAccess: (userId, draft) =>
      read().actionFailure
        ? throwError(
            () =>
              new HttpErrorResponse({
                status: 400,
                error: { error: 'current password is incorrect', code: 'validation_error' },
              }),
          )
        : of({
            user_id: userId,
            access: draft.access,
            previous_access: 'admin' as const,
            role: draft.access === 'none' ? ['customer'] : ['admin'],
            sessions_ended: draft.access === 'none',
          }),
    replySupportTicket: () => of(null),
    updateSupportTicket: () => of(null),
    resolveRefund: () => of(null),
    retryRefundReconciliation: () => of(null),
  };
}

function defaultResponses(): DashboardResponses {
  const meta = emptyMeta();
  const supportTicket: SupportTicketModel = {
    id: 'ticket-1',
    subject: 'Delivery',
    category: 'order',
    status: 'open',
    priority: 'high',
    messages: [],
    updated_at: '2026-11-05T00:00:00Z',
  };
  const refund: RefundRequestModel = {
    id: 'refund-1',
    order_id: 'order-1',
    reason: 'Damaged',
    status: 'pending',
    risk_score: 10,
    risk_signals: [],
    amount_satang: 19_900,
    currency: 'thb',
    payment_provider: 'stripe',
    payment_reference: 'pi_paid_42',
    created_at: '2026-11-05T00:00:00Z',
    updated_at: '2026-11-05T00:00:00Z',
  };
  return {
    users: of(
      onePage([
        {
          id: 'user-1',
          name: 'Buyer',
          lastname: 'One',
          age: 25,
          email: 'buyer@example.com',
          role: ['customer'],
          banned: false,
        },
      ]),
    ),
    products: of(
      onePage([
        {
          id: 'product-1',
          seller_id: 'seller-1',
          seller_name: 'Seller',
          name: 'Product',
          description: 'Description',
          price: 100,
          stock: 4,
          category: 'General',
          images: [],
        },
      ]),
    ),
    couponPage: of({ items: [couponFixture()], meta: { ...meta, total: 1, total_pages: 1 } }),
    supportTickets: of([supportTicket]),
    refundRequests: of([refund]),
    operations: of({
      orders: {
        total: 7,
        paid_gmv_satang: 123456,
        discount_satang: 1000,
        awaiting_payment: 1,
        awaiting_shipment: 2,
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
      generated_at: '2026-11-05T00:00:00Z',
    }),
    orderPage: of({ items: [], meta }),
    auditPage: of({ items: [], meta }),
    reservationPage: of({
      items: [
        {
          id: 'reservation-1',
          checkout_id: 'checkout-1',
          user_id: 'user-1',
          seller_id: 'seller-1',
          product_id: 'product-1',
          product_name: 'Product',
          quantity: 1,
          status: 'reserved',
          payment_status: 'pending',
          issue: 'stuck',
          overdue_seconds: 600,
          expires_at: '2026-11-05T00:00:00Z',
          created_at: '2026-11-05T00:00:00Z',
          updated_at: '2026-11-05T00:00:00Z',
        },
      ],
      meta: { ...meta, total: 1, total_pages: 1 },
    }),
    supportTicket,
    refund,
  };
}

function emptyMeta(): PageMeta {
  return { page: 1, limit: 20, total: 0, total_pages: 0 };
}

function couponFixture(): CouponModel {
  return {
    id: 'coupon-1',
    code: 'SAVE10',
    description: 'Launch offer',
    discount_type: 'percent',
    discount_value: 10,
    max_discount_satang: 0,
    min_spend_satang: 0,
    max_uses: 100,
    used_count: 0,
    reserved_count: 0,
    per_user_limit: 1,
    budget_satang: 0,
    redeemed_budget_satang: 0,
    reserved_budget_satang: 0,
    active: true,
    status: 'active',
    owner_type: 'platform',
    created_by_role: 'admin',
    visibility: 'public',
    coupon_type: 'platform',
    scope_type: 'all',
    stacking_group: 'platform',
    funded_by: 'platform',
    starts_at: '2026-11-01T00:00:00Z',
    ends_at: '2026-12-01T00:00:00Z',
  };
}

function userFixture(id: string): UserModel {
  return {
    id,
    name: 'Buyer',
    lastname: 'One',
    age: 25,
    email: `${id}@example.com`,
    role: ['customer'],
    banned: false,
  };
}
