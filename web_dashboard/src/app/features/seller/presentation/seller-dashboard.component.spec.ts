import { TestBed } from '@angular/core/testing';
import { of } from 'rxjs';

import { SellerApiService } from '../data-access/seller-api.service';
import type { InventoryMovementType } from '../domain/inventory-movement.model';
import { SellerDashboardComponent } from './seller-dashboard.component';

describe('SellerDashboardComponent', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SellerDashboardComponent],
      providers: [
        {
          provide: SellerApiService,
          useValue: {
            inventoryMovements: () =>
              of({
                items: [
                  movement('reserved', -1),
                  movement('committed', 0),
                  movement('released', 1),
                  movement('restocked', 1),
                ],
                meta: { page: 1, limit: 20, total: 3, total_pages: 2 },
              }),
            restockDemand: () =>
              of({
                items: [{ product_id: 'p1', product_name: 'Vitamin C Serum', waiting: 3 }],
                meta: { page: 1, limit: 10, total: 1, total_pages: 1 },
              }),
          },
        },
      ],
    }).compileComponents();
  });

  it('shows how many customers wait for each sold-out product', () => {
    const fixture = TestBed.createComponent(SellerDashboardComponent);
    fixture.componentRef.setInput('seller', sellerUser());
    fixture.detectChanges();

    const card = fixture.nativeElement.querySelector('[aria-labelledby="restock-demand-title"]');
    expect(card.textContent).toContain('Restock demand');
    expect(card.textContent).toContain('Vitamin C Serum');
    expect(card.textContent).toContain('3 waiting');

    fixture.componentInstance.store.demand.set([]);
    fixture.detectChanges();
    expect(card.textContent).toContain('No customers are waiting for a restock.');
  });

  it('renders the role-scoped movement ledger and pagination', () => {
    const fixture = TestBed.createComponent(SellerDashboardComponent);
    fixture.componentRef.setInput('seller', sellerUser());
    fixture.detectChanges();

    const text = fixture.nativeElement.textContent as string;
    expect(text).toContain('Example Shop');
    expect(text).toContain('Stock reserved');
    expect(text).toContain('Payment confirmed');
    expect(text).toContain('Stock released');
    expect(text).toContain('Returned to stock');
    expect(text).toContain('Page 1 of 2');
  });

  it('clears seller state before emitting logout', () => {
    const fixture = TestBed.createComponent(SellerDashboardComponent);
    fixture.componentRef.setInput('seller', sellerUser());
    let emitted = false;
    fixture.componentInstance.logoutRequested.subscribe(() => (emitted = true));

    fixture.componentInstance.logout();

    expect(emitted).toBe(true);
    expect(fixture.componentInstance.store.movements()).toEqual([]);
  });
});

function movement(type: InventoryMovementType, delta: number) {
  return {
    id: `movement-${type}`,
    reservation_id: 'reservation-1',
    checkout_id: 'checkout-1',
    seller_id: 'seller-1',
    product_id: 'product-1',
    product_name: 'Keyboard',
    quantity: 1,
    delta,
    type,
    reason: 'checkout_transition',
    created_at: '2026-11-06T00:00:00Z',
  };
}

function sellerUser() {
  return {
    id: 'seller-1',
    name: 'Seller',
    lastname: 'User',
    age: 30,
    email: 'seller@example.com',
    role: ['seller'],
    banned: false,
    shop_name: 'Example Shop',
  };
}
