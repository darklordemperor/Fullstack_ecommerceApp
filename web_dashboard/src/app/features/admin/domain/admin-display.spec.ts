import { remainingCouponUses } from './admin-display';

describe('remainingCouponUses', () => {
  it('does not count reservations twice', () => {
    expect(remainingCouponUses({ max_uses: 10, used_count: 4, reserved_count: 2 })).toBe('4');
  });

  it('reports an unlimited quota when max uses is zero', () => {
    expect(remainingCouponUses({ max_uses: 0, used_count: 50, reserved_count: 2 })).toBe(
      'Unlimited',
    );
  });
});
