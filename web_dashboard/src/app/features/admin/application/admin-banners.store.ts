import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { AdminApiService } from '../data-access/admin-api.service';
import type { HomeBannerListModel, HomeBannerModel } from '../domain/admin.models';

/** The most banners and the longest texts the API accepts. */
export const BANNER_MAX = 10;
export const BANNER_TITLE_MAX_LENGTH = 60;
export const BANNER_TEXT_MAX_LENGTH = 140;

/** Edits the home page's banners; customers see nothing of it until it is saved. */
@Injectable()
export class AdminBannersStore {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);
  private readonly saved = signal<HomeBannerListModel>({ version: 0, items: [] });

  readonly items = signal<readonly HomeBannerModel[]>([]);
  readonly busy = signal(false);
  readonly error = signal('');
  readonly notice = signal('');
  readonly changed = computed(
    () => JSON.stringify(this.items()) !== JSON.stringify(this.saved().items),
  );
  readonly totals = computed(() => this.saved().totals ?? {});
  readonly full = computed(() => this.items().length >= BANNER_MAX);

  load(): void {
    this.start();
    this.api
      .homeBanners()
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (list) => this.show(list),
        error: (error: HttpErrorResponse) => this.fail(error, 'Unable to load the banners.'),
      });
  }

  add(): void {
    if (!this.full()) this.items.update((items) => [...items, { title_en: '', title_th: '' }]);
  }

  change(index: number, changes: Partial<HomeBannerModel>): void {
    this.items.update((items) =>
      items.map((item, at) => (at === index ? { ...item, ...changes } : item)),
    );
  }

  /** Moves a banner one place up (-1) or down (1). */
  move(index: number, step: -1 | 1): void {
    const items = [...this.items()];
    const target = index + step;
    if (target < 0 || target >= items.length) return;
    [items[index], items[target]] = [items[target], items[index]];
    this.items.set(items);
  }

  remove(index: number): void {
    this.items.update((items) => items.filter((_, at) => at !== index));
  }

  upload(index: number, file: File): void {
    this.start();
    this.api
      .uploadBannerImage(file)
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (image) => {
          this.change(index, { image });
          this.busy.set(false);
        },
        error: (error: HttpErrorResponse) => this.fail(error, 'Unable to upload the picture.'),
      });
  }

  save(): void {
    if (this.items().some((item) => !item.title_en.trim() || !item.title_th.trim())) {
      this.error.set('Give every banner an English and a Thai title.');
      return;
    }
    this.start();
    this.api
      .saveHomeBanners({ version: this.saved().version, items: this.items() })
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (list) => {
          this.show(list);
          this.notice.set('Banners saved.');
        },
        error: (error: HttpErrorResponse) => this.fail(error, 'Unable to save the banners.'),
      });
  }

  private start(): void {
    this.busy.set(true);
    this.error.set('');
    this.notice.set('');
  }

  private show(list: HomeBannerListModel): void {
    this.saved.set(list);
    this.items.set(list.items);
    this.busy.set(false);
  }

  private fail(error: HttpErrorResponse, fallback: string): void {
    this.error.set(apiErrorMessage(error, fallback));
    this.busy.set(false);
  }
}
