import type { CouponModel } from './admin.models';

type CouponUsage = Pick<CouponModel, 'max_uses' | 'reserved_count' | 'used_count'>;

export function remainingCouponUses(coupon: CouponUsage): string {
  if (!coupon.max_uses) return 'Unlimited';
  return String(Math.max(coupon.max_uses - coupon.used_count - coupon.reserved_count, 0));
}
