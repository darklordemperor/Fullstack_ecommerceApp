import type { ReturnRequestModel } from './admin.models';
import {
  daysWaiting,
  returnIsOpen,
  returnItemsLabel,
  returnStatusLabel,
  returnSummary,
} from './returns';

const item = (overrides: Partial<ReturnRequestModel> = {}): ReturnRequestModel => ({
  id: 'r1',
  order_id: 'o1',
  seller_id: 's1',
  shop_name: 'Lamp Shop',
  customer_name: 'Ada',
  kind: 'refund',
  reason: 'damaged',
  status: 'requested',
  order_total_satang: 15000,
  created_at: '2026-12-01T00:00:00Z',
  updated_at: '2026-12-01T00:00:00Z',
  ...overrides,
});

describe('return display', () => {
  it('labels status, kind and reason', () => {
    expect(returnStatusLabel('shipped_back')).toBe('On its way back');
    expect(returnSummary(item())).toBe('Refund · Arrived damaged');
    expect(returnSummary(item({ kind: 'exchange', reason: 'wrong_item' }))).toBe(
      'Exchange · Wrong item',
    );
    expect(returnSummary(item({ reason: 'something_new' }))).toBe('Refund · something_new');
  });

  it('lists returned lines', () => {
    expect(
      returnItemsLabel(
        item({
          items: [
            { product_id: 'p1', name: 'Lamp', quantity: 2, price_satang: 100 },
            { product_id: 'p2', name: 'Shirt', variant_name: 'M', quantity: 1, price_satang: 50 },
          ],
        }),
      ),
    ).toBe('2 × Lamp, 1 × Shirt (M)');
    expect(returnItemsLabel(item())).toBe('');
  });

  it('knows which statuses still wait on someone', () => {
    expect(returnIsOpen('received')).toBe(true);
    expect(returnIsOpen('refund_requested')).toBe(false);
    expect(returnIsOpen('rejected')).toBe(false);
  });

  it('counts whole days since the last change', () => {
    const now = new Date('2026-12-04T12:00:00Z');
    expect(daysWaiting(item(), now)).toBe(3);
    expect(daysWaiting(item({ updated_at: '2026-12-05T00:00:00Z' }), now)).toBe(0);
    expect(daysWaiting(item({ updated_at: 'not a date' }), now)).toBe(0);
  });
});
