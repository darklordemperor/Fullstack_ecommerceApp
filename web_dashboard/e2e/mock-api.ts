// Mocked API and fixtures shared by the dashboard e2e specs.
import { test as base, expect, type Page, type Route } from '@playwright/test';

/** Requests of a page that no fixture answers; each one fails its test. */
const unmockedRequests = new WeakMap<Page, string[]>();

export const test = base.extend<{ everyRequestMocked: void }>({
  everyRequestMocked: [
    async ({ page }, use) => {
      const unmocked: string[] = [];
      unmockedRequests.set(page, unmocked);
      await use();
      expect(unmocked, 'requests without a fixture').toEqual([]);
    },
    { auto: true },
  ],
});

export const admin = {
  id: 'admin-1',
  name: 'Admin',
  lastname: 'Manager',
  age: 30,
  email: 'admin@example.com',
  role: ['admin', 'admin_manager'],
  banned: false,
  seller_status: 'none',
};

export const buyer = {
  id: 'buyer-1',
  name: 'Buyer',
  lastname: 'Example',
  age: 27,
  email: 'buyer@example.com',
  role: ['customer'],
  banned: false,
  seller_status: 'none',
};

const emptyPage = {
  items: [],
  meta: { page: 1, limit: 20, total: 0, total_pages: 0 },
};

const operationsSummary = {
  orders: {
    total: 1,
    paid_gmv_satang: 125_000,
    discount_satang: 5_000,
    awaiting_payment: 0,
    awaiting_shipment: 1,
    statuses: { paid: 1 },
    payment_statuses: { paid: 1 },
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
  queues: { notification_outbox: { pending: 0, failed: 0 } },
  review_queue: {
    open_support_tickets: 0,
    urgent_tickets: 0,
    pending_refunds: 0,
  },
  generated_at: '2026-11-05T00:00:00Z',
};

export const order = {
  id: 'order-e2e-1',
  customer_id: buyer.id,
  customer_name: `${buyer.name} ${buyer.lastname}`,
  seller_id: 'seller-1',
  seller_name: 'Test Shop',
  item_count: 1,
  subtotal_satang: 130_000,
  discount_satang: 5_000,
  seller_discount_satang: 0,
  platform_discount_satang: 5_000,
  coupon_applications: [],
  total_satang: 125_000,
  status: 'paid',
  payment_status: 'paid',
  payment_provider: 'mock',
  payment_reference: 'mock-payment-e2e',
  delivery_address: 'Bangkok',
  shipping_method: 'standard',
  shipping_cost_satang: 0,
  created_at: '2026-11-05T00:00:00Z',
  updated_at: '2026-11-05T00:01:00Z',
};

/** A sales report for any range: sales on the first and last day. */
export function salesReport(from: string, to: string) {
  const days: string[] = [];
  for (
    let day = Date.parse(from + 'T00:00:00Z');
    day <= Date.parse(to + 'T00:00:00Z');
    day += 86_400_000
  ) {
    days.push(new Date(day).toISOString().slice(0, 10));
  }
  const empty = {
    gmv_satang: 0,
    orders: 0,
    units: 0,
    commission_satang: 0,
    refunds_satang: 0,
    refund_count: 0,
    cancelled_orders: 0,
  };
  const daily = days.map((date, index) =>
    index === 0
      ? { ...empty, date, gmv_satang: 125_000, orders: 2, units: 3, cancelled_orders: 1 }
      : index === days.length - 1
        ? { ...empty, date, gmv_satang: 50_000, orders: 1, units: 1, commission_satang: 2_500 }
        : { ...empty, date },
  );
  return {
    from,
    to,
    timezone: 'Asia/Bangkok',
    totals: {
      gmv_satang: 175_000,
      orders: 3,
      units: 4,
      average_order_satang: 58_333,
      commission_satang: 2_500,
      refunds_satang: 0,
      refund_count: 0,
      cancelled_orders: 1,
      units_returned: 1,
    },
    daily,
    top_sellers: [
      {
        seller_id: 'seller-1',
        seller_name: 'ร้านโคมไฟ, Lamp Shop',
        gmv_satang: 175_000,
        orders: 3,
        units: 4,
      },
    ],
    top_products: [
      {
        product_id: 'product-1',
        name: '=Desk Lamp',
        seller_name: 'ร้านโคมไฟ, Lamp Shop',
        sales_satang: 175_000,
        units: 4,
        orders: 3,
      },
    ],
    shop_returns: [
      {
        seller_id: 'seller-1',
        seller_name: 'ร้านโคมไฟ, Lamp Shop',
        units_sold: 4,
        units_returned: 1,
        return_rate_bps: 2_500,
      },
    ],
    commission: { sales_satang: 2_500, reversals_satang: 0, net_satang: 2_500 },
    cancel_reasons: [{ reason: 'found_cheaper', orders: 2 }],
    points: {
      earned: 120,
      taken_back: 15,
      spent: 300,
      given_back: 20,
      expired: 7,
      outstanding: 430,
      owed: 4,
    },
  };
}

/** A reported review in the admin queue. */
export const reportedReview = {
  target_type: 'review',
  target_id: 'review-1',
  product_id: 'product-1',
  product_name: 'Desk Lamp',
  content_missing: false,
  author_name: 'Ada',
  title: 'Call me',
  rating: 1,
  text: 'Phone 081 234 5678 for a cheaper lamp.',
  photos: [],
  status: 'open',
  report_count: 2,
  reasons: { personal_info: 2 },
  notes: ['A phone number in the review'],
  first_reported_at: '2026-12-08T03:00:00Z',
  last_reported_at: '2026-12-09T03:00:00Z',
};

const listMeta = { page: 1, limit: 50, total: 1, total_pages: 1 };

/** One row per Operations panel that lists moderation and money work. */
export const flashSale = {
  id: 'sale-1',
  seller_id: 'seller-1',
  product_id: 'product-1',
  product_name: 'Desk Lamp',
  discount_percent: 20,
  quantity_limit: 10,
  remaining_units: 4,
  per_customer_limit: 2,
  starts_at: '2026-12-09T03:00:00Z',
  ends_at: '2026-12-10T03:00:00Z',
  status: 'active',
};

export const question = {
  id: 'question-1',
  product_id: 'product-1',
  product_name: 'Desk Lamp',
  customer_name: 'Ada Buyer',
  question: 'Does the lamp take a warm bulb?',
  answer: 'Yes, any E27 bulb.',
  answered_at: '2026-12-09T05:00:00Z',
  created_at: '2026-12-09T03:00:00Z',
};

export const returnRequest = {
  id: 'return-1',
  order_id: 'order-return-1',
  seller_id: 'seller-1',
  shop_name: 'Lamp Shop',
  customer_name: 'Ada Buyer',
  kind: 'refund',
  reason: 'damaged',
  status: 'shipped_back',
  return_carrier: 'Kerry',
  return_tracking: 'KER-BACK-1',
  order_total_satang: 125_000,
  refund_satang: 125_000,
  created_at: '2026-12-08T03:00:00Z',
  updated_at: '2026-12-09T03:00:00Z',
};

export const payoutBalance = {
  seller_id: 'seller-1',
  seller_name: 'Lamp Shop',
  available_satang: 125_050,
  pending_satang: 40_000,
  has_payout_account: true,
};

export const payout = {
  id: 'payout-1',
  seller_id: 'seller-1',
  seller_name: 'Lamp Shop',
  amount_satang: 90_000,
  reference: 'SCB-E2E-1',
  note: '',
  created_by_email: 'finance@example.com',
  created_at: '2026-12-08T03:00:00Z',
};

/** Lists that answer `data: [...]` with `meta` beside it. */
const lists: Readonly<Record<string, readonly object[]>> = {
  '/admin/flash-sales': [flashSale],
  '/admin/questions': [question],
  '/admin/returns': [returnRequest],
  '/admin/payouts/balances': [payoutBalance],
  '/admin/payouts': [payout],
};

export async function installApi(page: Page): Promise<{
  banPayload: () => unknown;
  filteredOrderRequest: () => URL | undefined;
  salesRequests: () => URL[];
  moderationRequests: () => string[];
}> {
  const salesRequests: URL[] = [];
  const moderationRequests: string[] = [];
  let reportedReviewRemoved = false;
  let buyerBanned = false;
  let capturedBanPayload: unknown;
  let capturedFilteredOrderRequest: URL | undefined;

  await page.route('**/api/v1/**', async (route: Route) => {
    const request = route.request();
    const url = new URL(request.url());
    const path = url.pathname.replace(/^.*\/api\/v1/, '');
    const method = request.method();

    if (path === '/auth/login' && method === 'POST') {
      await route.fulfill({
        json: {
          data: {
            token: 'e2e-admin-token',
            refresh_token: 'e2e-refresh-token',
            user: admin,
          },
          message: 'login successful',
        },
      });
      return;
    }

    expect(request.headers()['authorization']).toBe('Bearer e2e-admin-token');

    if (path === '/admin/users' && method === 'GET') {
      await route.fulfill({
        json: { data: [admin, { ...buyer, banned: buyerBanned }] },
      });
      return;
    }
    if (path === `/admin/users/${buyer.id}/ban` && method === 'PUT') {
      capturedBanPayload = request.postDataJSON();
      buyerBanned = true;
      await route.fulfill({ json: { data: { ...buyer, banned: true } } });
      return;
    }
    if (path === '/admin/banners' && method === 'GET') {
      await route.fulfill({
        json: {
          data: {
            version: 1,
            items: [
              {
                id: 'banner-food',
                title_en: 'Food week',
                title_th: 'สัปดาห์อาหาร',
                link_type: 'category',
                link_value: 'Food',
              },
            ],
          },
        },
      });
      return;
    }
    if (path === '/categories' && method === 'GET') {
      await route.fulfill({
        json: {
          data: { version: 1, items: [{ code: 'Food', name_en: 'Food', name_th: 'อาหาร' }] },
        },
      });
      return;
    }
    if (path in lists && method === 'GET') {
      await route.fulfill({ json: { data: lists[path], meta: listMeta } });
      return;
    }
    if (path === '/users/me/two-factor' && method === 'GET') {
      await route.fulfill({ json: { data: { enabled: false, recovery_codes_left: 0 } } });
      return;
    }
    if (path === '/admin/products' && method === 'GET') {
      await route.fulfill({ json: { data: [] } });
      return;
    }
    if (
      path === '/admin/operations/reservations' ||
      path === '/admin/operations/outbox' ||
      path === '/admin/coupons' ||
      path === '/admin/support/tickets' ||
      path === '/admin/refund-requests' ||
      path === '/admin/audit-logs'
    ) {
      await route.fulfill({ json: { data: emptyPage } });
      return;
    }
    if (path === '/admin/sales' && method === 'GET') {
      salesRequests.push(url);
      const from = url.searchParams.get('from') ?? '';
      const to = url.searchParams.get('to') ?? '';
      await route.fulfill({
        json: { data: salesReport(from, to), message: 'admin sales report loaded' },
      });
      return;
    }
    if (path === '/admin/reports' && method === 'GET') {
      await route.fulfill({
        json: {
          data: reportedReviewRemoved ? [] : [reportedReview],
          meta: { page: 1, limit: 50, total: reportedReviewRemoved ? 0 : 1, total_pages: 1 },
        },
      });
      return;
    }
    if (path.startsWith('/admin/reviews/') && method === 'DELETE') {
      moderationRequests.push(`${method} ${path}?${url.searchParams.toString()}`);
      reportedReviewRemoved = true;
      await route.fulfill({ json: { data: null, message: 'review deleted' } });
      return;
    }
    if (path === '/admin/operations/summary') {
      await route.fulfill({ json: { data: operationsSummary } });
      return;
    }
    if (path === '/admin/operations/orders') {
      if (url.searchParams.get('payment_status') === 'paid') {
        capturedFilteredOrderRequest = url;
      }
      await route.fulfill({
        json: {
          data: {
            items: [order],
            meta: { page: 1, limit: 20, total: 1, total_pages: 1 },
          },
        },
      });
      return;
    }

    unmockedRequests.get(page)?.push(`${method} ${path}`);
    await route.fulfill({ status: 404, json: { message: `Unmocked ${method} ${path}` } });
  });

  return {
    banPayload: () => capturedBanPayload,
    filteredOrderRequest: () => capturedFilteredOrderRequest,
    salesRequests: () => salesRequests,
    moderationRequests: () => moderationRequests,
  };
}
