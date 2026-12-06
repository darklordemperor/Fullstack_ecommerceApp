import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';

import { SellerApiService } from '../data-access/seller-api.service';
import { SellerDashboardStore } from './seller-dashboard.store';

describe('SellerDashboardStore', () => {
  it('loads and resets the seller ledger', () => {
    TestBed.configureTestingModule({
      providers: [
        SellerDashboardStore,
        {
          provide: SellerApiService,
          useValue: {
            inventoryMovements: () =>
              of({
                items: [movementFixture()],
                meta: { page: 1, limit: 20, total: 1, total_pages: 1 },
              }),
          },
        },
      ],
    });
    const store = TestBed.inject(SellerDashboardStore);

    store.load();

    expect(store.movements()).toHaveLength(1);
    expect(store.meta().total).toBe(1);
    store.reset();
    expect(store.movements()).toEqual([]);
  });

  it('loads restock demand separately from the ledger and resets it', () => {
    TestBed.configureTestingModule({
      providers: [
        SellerDashboardStore,
        {
          provide: SellerApiService,
          useValue: {
            restockDemand: () =>
              of({
                items: [{ product_id: 'p1', product_name: 'Serum', waiting: 3 }],
                meta: { page: 1, limit: 10, total: 1, total_pages: 1 },
              }),
          },
        },
      ],
    });
    const store = TestBed.inject(SellerDashboardStore);

    store.loadDemand();

    expect(store.demand()).toEqual([{ product_id: 'p1', product_name: 'Serum', waiting: 3 }]);
    expect(store.demandMeta().total).toBe(1);
    expect(store.demandLoading()).toBe(false);
    store.reset();
    expect(store.demand()).toEqual([]);
  });

  it('reports a restock demand failure without touching the ledger error', () => {
    TestBed.configureTestingModule({
      providers: [
        SellerDashboardStore,
        {
          provide: SellerApiService,
          useValue: {
            restockDemand: () => throwError(() => new HttpErrorResponse({ status: 503 })),
          },
        },
      ],
    });
    const store = TestBed.inject(SellerDashboardStore);

    store.loadDemand();

    expect(store.demandLoading()).toBe(false);
    expect(store.demandError()).toContain('Unable to load restock demand');
    expect(store.error()).toBe('');
  });

  it('exposes API failures and releases loading state', () => {
    TestBed.configureTestingModule({
      providers: [
        SellerDashboardStore,
        {
          provide: SellerApiService,
          useValue: {
            inventoryMovements: () => throwError(() => new HttpErrorResponse({ status: 503 })),
          },
        },
      ],
    });
    const store = TestBed.inject(SellerDashboardStore);

    store.load();

    expect(store.loading()).toBe(false);
    expect(store.error()).toContain('Unable to load inventory movements');
  });
});

function movementFixture() {
  return {
    id: 'movement-1',
    reservation_id: 'reservation-1',
    checkout_id: 'checkout-1',
    seller_id: 'seller-1',
    product_id: 'product-1',
    product_name: 'Keyboard',
    quantity: 1,
    delta: -1,
    type: 'reserved' as const,
    reason: 'checkout_started',
    created_at: '2026-11-06T00:00:00Z',
  };
}
