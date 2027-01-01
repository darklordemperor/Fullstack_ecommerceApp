import { resolveMediaUrl } from '../../../core/config/media-url';
import type { UserModel } from '../../../shared/domain/user.model';
import { remainingCouponUses } from '../domain/admin-display';
import type { CouponModel, ProductModel } from '../domain/admin.models';

export function formatCurrency(value: number): string {
  return new Intl.NumberFormat('th-TH', {
    style: 'currency',
    currency: 'THB',
    maximumFractionDigits: 0,
  }).format(value || 0);
}

export function formatSatang(value: number): string {
  return formatCurrency((value || 0) / 100);
}

export function formatDate(value?: string): string {
  if (!value) return '—';
  return new Intl.DateTimeFormat('en-GB', {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(new Date(value));
}

const dayFormat = new Intl.DateTimeFormat('en-GB', {
  day: 'numeric',
  month: 'short',
  year: 'numeric',
  timeZone: 'UTC',
});

/** A YYYY-MM-DD calendar date as "1 Dec 2026", whatever the viewer's time zone. */
export function formatDay(date: string): string {
  const time = Date.parse(`${date}T00:00:00Z`);
  return Number.isNaN(time) ? date : dayFormat.format(time);
}

export function userInitials(user: UserModel): string {
  return `${user.name?.[0] ?? ''}${user.lastname?.[0] ?? ''}`.toUpperCase();
}

/** An API time as the local time a `datetime-local` field shows. */
export function toLocalInput(time: string | undefined): string {
  if (!time) return '';
  const date = new Date(time);
  return new Date(date.getTime() - date.getTimezoneOffset() * 60_000).toISOString().slice(0, 16);
}

/** The time of a `datetime-local` field for the API; nothing for an empty one. */
export function fromLocalInput(value: string): string | undefined {
  return value ? new Date(value).toISOString() : undefined;
}

export function productImage(product: ProductModel, apiBaseUrl: string): string {
  const image = product.images?.find(Boolean);
  return image
    ? resolveMediaUrl(image, apiBaseUrl, true)
    : `https://picsum.photos/seed/${product.id}/160`;
}

export function couponRemainingBudget(coupon: CouponModel): string {
  if (!coupon.budget_satang) return 'Unlimited';
  return formatSatang(
    Math.max(
      coupon.budget_satang -
        (coupon.redeemed_budget_satang || 0) -
        (coupon.reserved_budget_satang || 0),
      0,
    ),
  );
}

export { remainingCouponUses as couponRemainingUses };
