import type { CouponModel } from './admin.models';

type CouponUsage = Pick<CouponModel, 'max_uses' | 'reserved_count' | 'used_count'>;

export function remainingCouponUses(coupon: CouponUsage): string {
  if (!coupon.max_uses) return 'Unlimited';
  return String(Math.max(coupon.max_uses - coupon.used_count - coupon.reserved_count, 0));
}

/**
 * Converts a typed baht amount ("1,250.5") to whole satang without floating
 * point error. Returns null unless it is a non-negative number with at most
 * two decimals.
 */
export function bahtToSatang(value: string): number | null {
  const match = /^(\d+)(?:\.(\d{1,2}))?$/.exec(value.trim().replaceAll(',', ''));
  if (!match) return null;
  const satang = Number(match[1]) * 100 + Number((match[2] ?? '').padEnd(2, '0'));
  return Number.isSafeInteger(satang) ? satang : null;
}

/** Shows satang as a plain baht amount for an input ("1250.50", "12"). */
export function satangToBahtInput(satang: number): string {
  const whole = Math.trunc(satang / 100);
  const fraction = Math.abs(satang % 100);
  return fraction === 0 ? String(whole) : `${whole}.${String(fraction).padStart(2, '0')}`;
}

/** Exact baht with satang ("฿1,250.50"), for payouts where every satang counts. */
export function formatBahtExact(satang: number): string {
  return new Intl.NumberFormat('th-TH', {
    style: 'currency',
    currency: 'THB',
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  }).format(satang / 100);
}
