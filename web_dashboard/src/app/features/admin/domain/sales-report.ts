import type { AdminSalesReportModel } from './admin.models';

/** The longest range the API accepts: one year, leap years included. */
export const SALES_RANGE_MAX_DAYS = 366;

/** The preset ranges, in days ending today. */
export const SALES_PRESETS = [7, 30, 90] as const;
export type SalesPreset = (typeof SALES_PRESETS)[number];

/** An inclusive range of Asia/Bangkok calendar days (YYYY-MM-DD). */
export interface SalesRange {
  readonly from: string;
  readonly to: string;
}

const DAY_MS = 24 * 60 * 60 * 1000;
/** Bangkok is UTC+7 all year (Thailand has no daylight saving). */
const BANGKOK_OFFSET_MS = 7 * 60 * 60 * 1000;
const DATE_PATTERN = /^\d{4}-\d{2}-\d{2}$/;

/** Today's date in Bangkok. */
export function bangkokToday(now: Date): string {
  return new Date(now.getTime() + BANGKOK_OFFSET_MS).toISOString().slice(0, 10);
}

/** Midnight UTC of a YYYY-MM-DD date, or NaN when it is not a real date. */
function dayNumber(date: string): number {
  if (!DATE_PATTERN.test(date)) return Number.NaN;
  const time = Date.parse(`${date}T00:00:00Z`);
  // Date.parse rolls 2026-02-30 over to March; reject it instead.
  return Number.isNaN(time) || new Date(time).toISOString().slice(0, 10) !== date
    ? Number.NaN
    : time;
}

/** The date `days` after (or before, when negative) `date`. */
export function addDays(date: string, days: number): string {
  return new Date(dayNumber(date) + days * DAY_MS).toISOString().slice(0, 10);
}

/** The preset's days ending today in Bangkok. */
export function presetRange(days: SalesPreset, now: Date): SalesRange {
  const to = bangkokToday(now);
  return { from: addDays(to, 1 - days), to };
}

/** Days in an inclusive range. */
export function rangeDays(range: SalesRange): number {
  return Math.round((dayNumber(range.to) - dayNumber(range.from)) / DAY_MS) + 1;
}

/** Why a custom range cannot be loaded, or null when it can. */
export function salesRangeError(range: SalesRange): string | null {
  if (!range.from || !range.to) return 'Choose both a start and an end date.';
  if (Number.isNaN(dayNumber(range.from)) || Number.isNaN(dayNumber(range.to))) {
    return 'Dates must be real calendar dates.';
  }
  if (range.from > range.to) return 'The start date must be on or before the end date.';
  if (rangeDays(range) > SALES_RANGE_MAX_DAYS) {
    return `Choose at most ${SALES_RANGE_MAX_DAYS} days (one year).`;
  }
  return null;
}

/** Satang as a plain baht decimal for spreadsheets ("1234.50", "-12.00"). */
export function satangToBahtDecimal(satang: number): string {
  const sign = satang < 0 ? '-' : '';
  const absolute = Math.abs(Math.trunc(satang));
  return `${sign}${Math.trunc(absolute / 100)}.${String(absolute % 100).padStart(2, '0')}`;
}

/**
 * One CSV field (RFC 4180). Text that a spreadsheet would run as a formula
 * (starting with =, +, -, @, tab or carriage return) is prefixed with an
 * apostrophe, since seller and product names are typed by sellers. A plain
 * number such as "-50.00" is left as it is.
 */
export function csvField(value: string | number): string {
  let text = String(value);
  if (/^[=+\-@\t\r]/.test(text) && !/^-?\d+(\.\d+)?$/.test(text)) text = `'${text}`;
  return /[",\r\n]/.test(text) ? `"${text.replaceAll('"', '""')}"` : text;
}

/** Rows as CSV text with CRLF line endings. */
export function toCsv(rows: readonly (readonly (string | number)[])[]): string {
  return rows.map((row) => row.map(csvField).join(',')).join('\r\n') + '\r\n';
}

/** Every day of the report: money in baht, counts as numbers. */
export function dailySalesCsv(report: AdminSalesReportModel): string {
  return toCsv([
    [
      'date',
      'gmv_baht',
      'orders',
      'units',
      'commission_baht',
      'refunds_baht',
      'refund_count',
      'cancelled_orders',
    ],
    ...report.daily.map((day) => [
      day.date,
      satangToBahtDecimal(day.gmv_satang),
      day.orders,
      day.units,
      satangToBahtDecimal(day.commission_satang),
      satangToBahtDecimal(day.refunds_satang),
      day.refund_count,
      day.cancelled_orders,
    ]),
  ]);
}

/** Top sellers then top products, one table with a `list` column. */
export function topListsCsv(report: AdminSalesReportModel): string {
  return toCsv([
    ['list', 'rank', 'id', 'name', 'seller', 'sales_baht', 'orders', 'units'],
    ...report.top_sellers.map((seller, index) => [
      'seller',
      index + 1,
      seller.seller_id,
      seller.seller_name,
      seller.seller_name,
      satangToBahtDecimal(seller.gmv_satang),
      seller.orders,
      seller.units,
    ]),
    ...report.top_products.map((product, index) => [
      'product',
      index + 1,
      product.product_id,
      product.name,
      product.seller_name,
      satangToBahtDecimal(product.sales_satang),
      product.orders,
      product.units,
    ]),
  ]);
}

/** A rate in basis points as a percentage with one decimal ("7.5%"). */
export function returnRatePercent(bps: number): string {
  return `${(bps / 100).toFixed(1)}%`;
}

/** The most returned shops, with their units and rate (a decimal percent). */
export function shopReturnsCsv(report: AdminSalesReportModel): string {
  return toCsv([
    ['rank', 'seller_id', 'seller', 'units_sold', 'units_returned', 'return_rate_percent'],
    ...report.shop_returns.map((shop, index) => [
      index + 1,
      shop.seller_id,
      shop.seller_name,
      shop.units_sold,
      shop.units_returned,
      (shop.return_rate_bps / 100).toFixed(2),
    ]),
  ]);
}

/** File name for an export, e.g. `sales-daily-2026-11-10_2026-12-09.csv`. */
export function salesCsvFileName(kind: 'daily' | 'top' | 'returns', report: SalesRange): string {
  return `sales-${kind}-${report.from}_${report.to}.csv`;
}
