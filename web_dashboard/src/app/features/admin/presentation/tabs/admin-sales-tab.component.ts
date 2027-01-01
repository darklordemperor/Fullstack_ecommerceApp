import { ChangeDetectionStrategy, Component, computed, inject } from '@angular/core';

import { AdminSalesStore } from '../../application/admin-sales.store';
import { formatBahtExact } from '../../domain/admin-display';
import { cancelReasonLabel } from '../../domain/cancel-reasons';
import { type ChartPoint, barChart } from '../../domain/sales-chart';
import {
  SALES_PRESETS,
  SALES_RANGE_MAX_DAYS,
  rangeDays,
  returnRatePercent,
} from '../../domain/sales-report';
import { formatDay, formatSatang } from '../admin-view';

const compactNumber = new Intl.NumberFormat('en', {
  notation: 'compact',
  maximumFractionDigits: 1,
});

/** "฿12.5K" for an axis label; satang in, whole baht shown. */
export function formatCompactBaht(satang: number): string {
  return `฿${compactNumber.format(satang / 100)}`;
}

/** A sentence describing a daily series, read in place of its chart. */
export function seriesSummary(
  name: string,
  points: readonly ChartPoint[],
  format: (value: number) => string,
): string {
  if (points.length === 0) return `No ${name} data.`;
  const first = formatDay(points[0].label);
  const last = formatDay(points[points.length - 1].label);
  const total = points.reduce((sum, point) => sum + point.value, 0);
  if (total === 0) return `No ${name} from ${first} to ${last}.`;
  const best = points.reduce((top, point) => (point.value > top.value ? point : top));
  return (
    `${format(total)} ${name} from ${first} to ${last} (${points.length} days); ` +
    `the highest day was ${formatDay(best.label)} with ${format(best.value)}.`
  );
}

/**
 * Platform sales for a range of Bangkok calendar days: totals, daily GMV and
 * order charts with a table alternative, top sellers and products,
 * commission, refunds and cancellations, and CSV export.
 */
@Component({
  selector: 'app-admin-sales-tab',
  templateUrl: './admin-sales-tab.component.html',
  providers: [AdminSalesStore],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminSalesTabComponent {
  readonly store = inject(AdminSalesStore);
  readonly presets = SALES_PRESETS;
  readonly maxDays = SALES_RANGE_MAX_DAYS;
  readonly formatSatang = formatSatang;
  readonly formatBaht = formatBahtExact;
  readonly formatDay = formatDay;
  readonly formatCompactBaht = formatCompactBaht;
  readonly returnRate = returnRatePercent;
  readonly cancelReason = cancelReasonLabel;
  readonly count = (value: number) => value.toLocaleString('en');

  /** What happened to loyalty points in the range, one line each. */
  readonly pointRows = computed(() => {
    const points = this.store.report()?.points;
    if (!points) return [];
    return [
      { label: 'Given for delivered orders', points: points.earned },
      { label: 'Taken back after a refund', points: points.taken_back },
      { label: 'Spent in checkouts', points: points.spent },
      { label: 'Given back (not paid, or refunded)', points: points.given_back },
      { label: 'Expired unused', points: points.expired },
    ];
  });

  private readonly gmvPoints = computed<ChartPoint[]>(
    () =>
      this.store.report()?.daily.map((day) => ({ label: day.date, value: day.gmv_satang })) ?? [],
  );
  private readonly orderPoints = computed<ChartPoint[]>(
    () => this.store.report()?.daily.map((day) => ({ label: day.date, value: day.orders })) ?? [],
  );
  readonly gmvChart = computed(() => barChart(this.gmvPoints()));
  readonly ordersChart = computed(() => barChart(this.orderPoints()));
  readonly gmvSummary = computed(() =>
    seriesSummary('GMV', this.gmvPoints(), (value) => formatBahtExact(value)),
  );
  readonly ordersSummary = computed(() =>
    seriesSummary('paid orders', this.orderPoints(), (value) => String(value)),
  );
  readonly days = computed(() => {
    const report = this.store.report();
    return report ? rangeDays(report) : 0;
  });

  constructor() {
    this.store.refresh();
  }

  value(event: Event): string {
    return (event.target as HTMLInputElement).value;
  }

  /** Whole numbers for the orders axis; halves of small maxima are skipped. */
  orderTick(value: number): string {
    return Number.isInteger(value) ? String(value) : '';
  }
}
