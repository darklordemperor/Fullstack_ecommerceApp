import { DOCUMENT } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import type { Subscription } from 'rxjs';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { AdminApiService } from '../data-access/admin-api.service';
import type { AdminSalesReportModel } from '../domain/admin.models';
import {
  type SalesPreset,
  type SalesRange,
  bangkokToday,
  dailySalesCsv,
  presetRange,
  salesCsvFileName,
  shopReturnsCsv,
  salesRangeError,
  topListsCsv,
} from '../domain/sales-report';

/** A preset (days ending today) or the custom from/to range. */
export type SalesRangeChoice = SalesPreset | 'custom';

/** The preset the tab opens with. */
export const DEFAULT_SALES_PRESET: SalesPreset = 30;

/**
 * The admin sales dashboard: the chosen range of Asia/Bangkok days, the
 * report the API built for it, and CSV export of that report.
 */
@Injectable()
export class AdminSalesStore {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);
  private readonly document = inject(DOCUMENT);
  private request?: Subscription;

  /** The clock; tests replace it. */
  now: () => Date = () => new Date();

  readonly choice = signal<SalesRangeChoice>(DEFAULT_SALES_PRESET);
  /** The range of the report shown (or loading). */
  readonly range = signal<SalesRange>({ from: '', to: '' });
  readonly customFrom = signal('');
  readonly customTo = signal('');
  readonly customError = signal('');
  readonly report = signal<AdminSalesReportModel | null>(null);
  readonly loading = signal(false);
  readonly error = signal('');

  /** Today in Bangkok, the latest date the custom picker offers. */
  today(): string {
    return bangkokToday(this.now());
  }

  /** Loads a preset range ending today. */
  selectPreset(days: SalesPreset): void {
    const range = presetRange(days, this.now());
    this.choice.set(days);
    this.customError.set('');
    this.customFrom.set(range.from);
    this.customTo.set(range.to);
    this.load(range);
  }

  /** Loads the custom from/to range once it is valid. */
  applyCustom(): void {
    const range = { from: this.customFrom(), to: this.customTo() };
    const problem = salesRangeError(range);
    this.customError.set(problem ?? '');
    if (problem) return;
    this.choice.set('custom');
    this.load(range);
  }

  /** Loads the current range again. */
  refresh(): void {
    const range = this.range();
    if (range.from) this.load(range);
    else this.selectPreset(DEFAULT_SALES_PRESET);
  }

  /** Downloads every day of the report as CSV. */
  exportDaily(): void {
    const report = this.report();
    if (report) this.download(salesCsvFileName('daily', report), dailySalesCsv(report));
  }

  /** Downloads the most returned shops as CSV. */
  exportShopReturns(): void {
    const report = this.report();
    if (report) this.download(salesCsvFileName('returns', report), shopReturnsCsv(report));
  }

  /** Downloads the top sellers and products as CSV. */
  exportTopLists(): void {
    const report = this.report();
    if (report) this.download(salesCsvFileName('top', report), topListsCsv(report));
  }

  private load(range: SalesRange): void {
    this.range.set(range);
    this.loading.set(true);
    this.error.set('');
    this.request?.unsubscribe();
    this.request = this.api
      .salesReport(range.from, range.to)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (report) => {
          this.report.set(report);
          this.loading.set(false);
        },
        error: (error: HttpErrorResponse) => {
          this.error.set(apiErrorMessage(error, 'Unable to load the sales report.'));
          this.loading.set(false);
        },
      });
  }

  /**
   * Saves text as a file. The byte order mark lets spreadsheet apps read
   * Thai shop and product names as UTF-8.
   */
  private download(fileName: string, csv: string): void {
    const url = URL.createObjectURL(new Blob(['﻿', csv], { type: 'text/csv;charset=utf-8' }));
    const link = this.document.createElement('a');
    link.href = url;
    link.download = fileName;
    link.click();
    setTimeout(() => URL.revokeObjectURL(url));
  }
}
