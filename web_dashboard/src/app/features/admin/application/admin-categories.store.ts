import { HttpErrorResponse } from '@angular/common/http';
import { DestroyRef, Injectable, computed, inject, signal } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { apiErrorMessage } from '../../../core/http/api-error-message';
import { AdminApiService } from '../data-access/admin-api.service';
import type { ProductCategoryListModel, ProductCategoryModel } from '../domain/admin.models';

/** The most categories and the longest name the API accepts. */
export const CATEGORY_MAX = 30;
export const CATEGORY_NAME_MAX_LENGTH = 40;

/** Edits the list of product categories; nothing changes in the shop until it is saved. */
@Injectable()
export class AdminCategoriesStore {
  private readonly api = inject(AdminApiService);
  private readonly destroyRef = inject(DestroyRef);
  private readonly saved = signal<ProductCategoryListModel>({ version: 0, items: [] });

  readonly items = signal<readonly ProductCategoryModel[]>([]);
  readonly busy = signal(false);
  readonly error = signal('');
  readonly notice = signal('');
  readonly changed = computed(
    () => JSON.stringify(this.items()) !== JSON.stringify(this.saved().items),
  );
  readonly full = computed(() => this.items().length >= CATEGORY_MAX);

  load(): void {
    this.busy.set(true);
    this.error.set('');
    this.notice.set('');
    this.api
      .productCategories()
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (list) => this.show(list),
        error: (error: HttpErrorResponse) => this.fail(error, 'Unable to load the categories.'),
      });
  }

  add(): void {
    if (!this.full())
      this.items.update((items) => [...items, { code: '', name_en: '', name_th: '' }]);
  }

  rename(index: number, field: 'name_en' | 'name_th', name: string): void {
    this.items.update((items) =>
      items.map((item, at) => (at === index ? { ...item, [field]: name } : item)),
    );
  }

  /** Moves a category one place up (-1) or down (1). */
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

  save(): void {
    if (this.items().some((item) => !item.name_en.trim() || !item.name_th.trim())) {
      this.error.set('Give every category an English and a Thai name.');
      return;
    }
    this.busy.set(true);
    this.error.set('');
    this.notice.set('');
    this.api
      .saveProductCategories({ version: this.saved().version, items: this.items() })
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: (list) => {
          this.show(list);
          this.notice.set('Categories saved. The shop shows them now.');
        },
        error: (error: HttpErrorResponse) => this.fail(error, 'Unable to save the categories.'),
      });
  }

  private show(list: ProductCategoryListModel): void {
    this.saved.set(list);
    this.items.set(list.items);
    this.busy.set(false);
  }

  private fail(error: HttpErrorResponse, fallback: string): void {
    this.error.set(apiErrorMessage(error, fallback));
    this.busy.set(false);
  }
}
