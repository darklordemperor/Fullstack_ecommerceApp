import type { UserModel } from '../../../shared/domain/user.model';
import type { CouponModel, ProductModel } from '../domain/admin.models';
import {
  couponRemainingBudget,
  couponRemainingUses,
  formatCurrency,
  formatDate,
  formatSatang,
  productImage,
  userInitials,
} from './admin-view';

describe('admin view helpers', () => {
  it('formats baht and satang values', () => {
    expect(formatCurrency(1234)).toContain('1,234');
    expect(formatSatang(123400)).toContain('1,234');
  });

  it('formats dates and empty values', () => {
    expect(formatDate()).toBe('—');
    expect(formatDate('2026-11-05T00:00:00Z')).toContain('2026');
  });

  it('builds user initials safely', () => {
    expect(userInitials(userFixture())).toBe('AU');
    expect(userInitials({ ...userFixture(), name: '', lastname: '' })).toBe('');
  });

  it('uses product images with a stable fallback', () => {
    expect(productImage(productFixture(), 'http://localhost:8080/api/v1')).toBe(
      'https://example.com/product.png',
    );
    expect(
      productImage({ ...productFixture(), images: [] }, 'http://localhost:8080/api/v1'),
    ).toContain('/seed/product-1/');
    expect(
      productImage(
        {
          ...productFixture(),
          images: ['/media/images/product/0123456789abcdef0123456789abcdef.jpg'],
        },
        'http://localhost:8080/api/v1',
      ),
    ).toBe('http://localhost:8080/media/images/product/0123456789abcdef0123456789abcdef-thumb.jpg');
  });

  it('formats coupon quota and budget remaining', () => {
    expect(couponRemainingUses(couponFixture())).toBe('7');
    expect(couponRemainingBudget(couponFixture())).toContain('700');
    expect(couponRemainingBudget({ ...couponFixture(), budget_satang: 0 })).toBe('Unlimited');
  });
});

function userFixture(): UserModel {
  return {
    id: 'admin-1',
    name: 'Admin',
    lastname: 'User',
    age: 30,
    email: 'admin@example.com',
    role: ['admin'],
    banned: false,
  };
}

function productFixture(): ProductModel {
  return {
    id: 'product-1',
    seller_id: 'seller-1',
    seller_name: 'Seller',
    name: 'Product',
    description: 'Description',
    price: 100,
    stock: 5,
    category: 'General',
    images: ['https://example.com/product.png'],
  };
}

function couponFixture(): CouponModel {
  return {
    id: 'coupon-1',
    code: 'SAVE10',
    description: 'Offer',
    discount_type: 'percent',
    discount_value: 10,
    max_discount_satang: 0,
    min_spend_satang: 0,
    max_uses: 10,
    used_count: 2,
    reserved_count: 1,
    per_user_limit: 1,
    budget_satang: 100000,
    redeemed_budget_satang: 20000,
    reserved_budget_satang: 10000,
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
