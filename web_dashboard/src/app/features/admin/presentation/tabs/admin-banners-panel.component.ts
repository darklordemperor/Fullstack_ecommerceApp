import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import { API_BASE_URL } from '../../../../core/config/api-base-url';
import { resolveMediaUrl } from '../../../../core/config/media-url';
import {
  AdminBannersStore,
  BANNER_TEXT_MAX_LENGTH,
  BANNER_TITLE_MAX_LENGTH,
} from '../../application/admin-banners.store';
import type { HomeBannerLink } from '../../domain/admin.models';
import { fromLocalInput, toLocalInput } from '../admin-view';

/** Adds, changes, orders and plans the banners of the app's home page. */
@Component({
  selector: 'app-admin-banners-panel',
  templateUrl: './admin-banners-panel.component.html',
  providers: [AdminBannersStore],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminBannersPanelComponent {
  readonly store = inject(AdminBannersStore);
  private readonly apiBaseUrl = inject(API_BASE_URL);
  readonly titleMaxLength = BANNER_TITLE_MAX_LENGTH;
  readonly textMaxLength = BANNER_TEXT_MAX_LENGTH;
  readonly localTime = toLocalInput;
  readonly time = fromLocalInput;
  readonly links: readonly { value: HomeBannerLink; label: string }[] = [
    { value: '', label: 'Nothing' },
    { value: 'product', label: 'Product (id)' },
    { value: 'shop', label: 'Shop (id)' },
    { value: 'category', label: 'Category (code)' },
  ];

  constructor() {
    this.store.load();
  }

  value(event: Event): string {
    return (event.target as HTMLInputElement | HTMLSelectElement).value;
  }

  picture(image: string): string {
    return resolveMediaUrl(image, this.apiBaseUrl, true);
  }

  /** Empty for a banner that is not saved yet. */
  totals(id: string | undefined): string {
    if (!id) return '';
    const { shown, tapped } = this.store.totals()[id] ?? { shown: 0, tapped: 0 };
    const count = (value: number) => value.toLocaleString('en');
    const share = shown > 0 ? ` (${((tapped / shown) * 100).toFixed(1)}%)` : '';
    return `Shown ${count(shown)} · Tapped ${count(tapped)}${share}`;
  }

  setLink(index: number, link: string): void {
    this.store.change(index, { link_type: link as HomeBannerLink, link_value: '' });
  }

  upload(index: number, event: Event): void {
    const input = event.target as HTMLInputElement;
    const file = input.files?.[0];
    if (file) this.store.upload(index, file);
    // The same file can be chosen again after a failure.
    input.value = '';
  }
}
