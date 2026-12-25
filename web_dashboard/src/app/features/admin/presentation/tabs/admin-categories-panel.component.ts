import { ChangeDetectionStrategy, Component, inject } from '@angular/core';

import {
  AdminCategoriesStore,
  CATEGORY_NAME_MAX_LENGTH,
} from '../../application/admin-categories.store';

/** Adds, renames, reorders and removes the categories shoppers filter by. */
@Component({
  selector: 'app-admin-categories-panel',
  templateUrl: './admin-categories-panel.component.html',
  providers: [AdminCategoriesStore],
  changeDetection: ChangeDetectionStrategy.OnPush,
})
export class AdminCategoriesPanelComponent {
  readonly store = inject(AdminCategoriesStore);
  readonly nameMaxLength = CATEGORY_NAME_MAX_LENGTH;

  constructor() {
    this.store.load();
  }

  value(event: Event): string {
    return (event.target as HTMLInputElement).value;
  }
}
