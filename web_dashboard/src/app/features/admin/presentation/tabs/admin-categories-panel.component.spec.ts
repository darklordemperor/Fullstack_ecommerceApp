import { HttpErrorResponse } from '@angular/common/http';
import { ComponentFixture, TestBed } from '@angular/core/testing';
import { of, throwError } from 'rxjs';

import { AdminApiService } from '../../data-access/admin-api.service';
import type { ProductCategoryListModel } from '../../domain/admin.models';
import { AdminCategoriesPanelComponent } from './admin-categories-panel.component';

const food = { code: 'Food', name_en: 'Food', name_th: 'อาหาร' };
const sports = { code: 'Sports', name_en: 'Sports', name_th: 'กีฬา' };

describe('AdminCategoriesPanelComponent', () => {
  const api = {
    productCategories: vi.fn(() => of({ version: 3, items: [food, sports] })),
    saveProductCategories: vi.fn((list: ProductCategoryListModel) =>
      of({ version: list.version + 1, items: list.items }),
    ),
  };
  let fixture: ComponentFixture<AdminCategoriesPanelComponent>;
  let page: HTMLElement;

  beforeEach(async () => {
    vi.clearAllMocks();
    await TestBed.configureTestingModule({
      imports: [AdminCategoriesPanelComponent],
      providers: [{ provide: AdminApiService, useValue: api }],
    }).compileComponents();
    fixture = TestBed.createComponent(AdminCategoriesPanelComponent);
    fixture.detectChanges();
    page = fixture.nativeElement as HTMLElement;
  });

  const click = (label: string): void => {
    const button = [...page.querySelectorAll('button')].find(
      (item) => (item.getAttribute('aria-label') ?? item.textContent?.trim()) === label,
    );
    button?.click();
    fixture.detectChanges();
  };
  const type = (index: number, name: string): void => {
    const field = page.querySelectorAll('input')[index];
    field.value = name;
    field.dispatchEvent(new Event('input'));
    fixture.detectChanges();
  };

  it('saves the renamed, reordered and new categories with the version it read', () => {
    click('Save categories');
    expect(api.saveProductCategories).not.toHaveBeenCalled();

    type(0, 'Groceries');
    click('Move down Groceries');
    click('Add category');
    click('Save categories');
    expect(page.textContent).toContain('Give every category an English and a Thai name.');
    expect(api.saveProductCategories).not.toHaveBeenCalled();

    type(4, 'Toys');
    type(5, 'ของเล่น');
    click('Save categories');
    expect(api.saveProductCategories).toHaveBeenCalledWith({
      version: 3,
      items: [
        sports,
        { ...food, name_en: 'Groceries' },
        { code: '', name_en: 'Toys', name_th: 'ของเล่น' },
      ],
    });
    expect(page.textContent).toContain('Categories saved.');
  });

  it('keeps the edits and says why when the API refuses', () => {
    api.saveProductCategories.mockReturnValueOnce(
      throwError(
        () =>
          new HttpErrorResponse({
            status: 409,
            error: { code: 'category_in_use', error: 'products still use this category' },
          }),
      ),
    );
    click('Remove Food');
    click('Save categories');
    expect(page.querySelector('[role="alert"]')?.textContent).toContain(
      'products still use this category',
    );
    expect(page.querySelectorAll('li')).toHaveLength(1);
  });
});
