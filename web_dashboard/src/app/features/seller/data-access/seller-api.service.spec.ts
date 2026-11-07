import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting, HttpTestingController } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';

import { SellerApiService } from './seller-api.service';

describe('SellerApiService', () => {
  let api: SellerApiService;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    api = TestBed.inject(SellerApiService);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => http.verify());

  it('loads a bounded seller inventory movement page', () => {
    api.inventoryMovements(2).subscribe((page) => {
      expect(page.meta.page).toBe(2);
      expect(page.items[0]?.type).toBe('reserved');
    });

    const request = http.expectOne(
      (candidate) =>
        candidate.url.endsWith('/seller/inventory-movements') &&
        candidate.params.get('page') === '2' &&
        candidate.params.get('limit') === '20',
    );
    expect(request.request.method).toBe('GET');
    request.flush({
      data: {
        items: [
          {
            id: 'movement-1',
            reservation_id: 'reservation-1',
            checkout_id: 'checkout-1',
            seller_id: 'seller-1',
            product_id: 'product-1',
            product_name: 'Keyboard',
            quantity: 1,
            delta: -1,
            type: 'reserved',
            reason: 'checkout_started',
            created_at: '2026-11-06T00:00:00Z',
          },
        ],
        meta: { page: 2, limit: 20, total: 21, total_pages: 2 },
      },
    });
  });
});
